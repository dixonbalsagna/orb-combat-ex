class_name AnimFighter
extends RefCounted
## The animator of one fighter (slice A1 of docs/animation/pose-pipeline.md): from the sim's state and events it solves a
## pose on rig R1 once a frame, and every pane's mannequin is written from it. Key poses come from data/anim/; between
## them it does the timing, easing, lag, overshoot and reactions. Render only: it reads the sim (fighter state, the running
## exchange's beats, events) and never writes it, draws no sim random numbers, and moves no anchor: a strike's contact
## pose lands on the beat's own time.
##
## The provisional part cue (until Combat's composer emits one): the running exchange is read straight from
## S.dirS.ex.beats. Its `strike` beats say when each blow lands and who throws it, its `rush` beats when a fighter
## closes, and every beat is scheduled before it fires, so the wind-up can start early enough. The pose layers, in order:
##   base (state, stance, movement, smoothed) -> cue pose -> approach or strike part -> beam -> reaction -> drift,
##   shiver and spring chains on the extras.
## What is not here yet (later slices): IK to the defender's socket and the ground, situation adaptation, the style
## modifier stack, inertialisation across parts, interpolation between tick states.

const DT := 1.0 / 60.0
const STANCES := ["aggressive", "defensive", "evasive", "escape"]

var slot: int = 0
var gslot: int = 0                    # the body's place among all the match's bodies (a stage: fight * 2 + slot): the input slot a host reads for him
var q: Array[Quaternion] = []
var hips := Vector3.ZERO
var curl := Vector2.ZERO
var root_off := Vector3.ZERO
var gq: Array[Quaternion] = []
var gp := PackedVector3Array()
var frame: int = -1
var version: int = 0                   # bumped by every real solve; a body skips its bone writes when it has this one
var resting: bool = false               # built afresh when it went away, and not worked on until it is back (RenderAnim.consume)
var _lag_k: float = -1.0
var _settle: int = 0
var _bkey: int = -1
var _bkey2: int = -1
var _was_down: bool = false              # polish: a get-up after a fall (the rise out of the crouch is slower when worn)
var _rise_t0: float = -1.0
var _rise_dur: float = 0.3
var _air_w: float = 0.0                  # hovering, for the bob
var _lean: float = 0.0                  # the lean into acceleration, smoothed (rad)
var _prev_x: float = 0.0
var _have_x: bool = false
var _prev_cx: float = 0.0
var _smear: float = 0.0                 # the contact catch: how far behind the anchor the body is drawn (model units), decaying
var _smear_t0: float = -10.0
var press: Dictionary = {}             # press styles (docs/animation/press-styles.md): the style of the blow playing and where it is, for VFX (empty when none)
var _gest: Dictionary = {}              # an intro gesture playing: {id, t0, dur, w, mask (group names), pose (a single pose, not a sequence)}
var riposte: Dictionary = {}           # a riposte blow playing (press-styles.md section 12): {kind light or heavy, reversal, sure, ticks_to_contact}, for VFX; empty when none
var _rip_cue: Dictionary = {}          # the riposte cue's word (kind, the tick it came, ticks ahead): shown to VFX until the blow's own beat takes over
var _stag_t0: float = -10.0            # when a stagger cue last played his stagger (the old stunTicks watch yields to it)
var zip: Dictionary = {}               # the LT zip (docs/animation/zip.md): its phase and look for VFX, empty when no zip is playing
var zip_path: Array = []               # where the zipping body was over the last solves: {T, x, y, phase}, newest last (the path of the body for the blur)
var _zip: Dictionary = {}              # the zip told to this body (AnimZip.start), cleared when it is over
var _zh: Dictionary = {}               # held by a zip (carried, lifted): {kind, t0, dur}
var _zip_tilt: float = 0.0             # the body turned along its path (rad), smoothed
var _zip_keep: float = 0.0             # the part of that pitch taken back so it does not tip a fast body onto its feet (AnimZip._off_the_feet, world rad)
var _zip_dy: float = 0.0               # the lifted fighter's cosmetic rise (model units)
var _zip_phase: String = ""
var flight_loop: bool = false             # a flight strike's arc over or under is in flight (the cue's path word): only then does a bowed rush take the loop's tilt (zip.json `loop`); every other bowed rush keeps the zip's own
var zip_cue: Dictionary = {}              # the plan the last zip_light or zip_heavy cue announced: {kind, tell, in, dur, reach_before, reach_after, T} (VFX, Camera)
var zip_exit: Dictionary = {}             # the last zip_out cue: {kind, x, y, out, reading, T}
var _drop: Dictionary = {}                # a drop in progress: {t0, landed}
var _zip_end: Dictionary = {}           # the zip_end cue's word for the live zip: {reason, T}
var _zip_last_end: String = ""         # how the last live zip ended (for VFX and the tests)
var _zip_depth: float = 0.0            # a pass: how far toward the camera the body is drawn (model units), render only
var _zblend: Dictionary = {}           # the carry from the last zip pose into the next pose: {t0, n, q, hips, curl}
var _zq: Array[Quaternion] = []        # the last zip pose (solved each tick of a live zip)
var _zh0 := Vector3.ZERO
var _zc0 := Vector2(0.5, 0.5)
var press_ring: Array = []             # the last solved poses while a styled blow plays or a rush flies, newest last: {T, tick, q, hips, curl, root_off, pos, vface}: the afterimages (press_pose; `AnimCapsules.read_kept` reads one as capsules)
var press_path: Array = []             # the striking limb's tip over the same solves (model space, root_off included), newest last: {T, tip}
var _ci_latch: Array = [Vector2.ZERO, Vector2.ZERO]   # the contact point a styled blow landed on (the first limb, the second), kept through the hold
var _ci_latch_tc: Array = [-1.0, -1.0]
var _pr_cache: Dictionary = {}         # blow id -> its press style, decided the first time the blow is seen
var _rel_age: int = 0                 # ticks since the last listed blow's contact, plus one (0: none): the striking arm's release is rate-limited while it runs
var _rel_part: String = ""
var _pr_carry: float = 0.0             # a listed blow's forward carry after the contact, outside the contact solve's lunge: the hand stays where it landed while the body drives on
var _pr_dx: float = 0.0                # the body drawn this far ahead (model units): the wind-up's lean back, the release's lunge
var _pr_q: Array[Quaternion] = []      # the pose of the last styled solve (before the contact solve) ...
var _pr_hips := Vector3.ZERO
var _pr_curl := Vector2.ZERO
var _pr_T: float = -10.0
var _pr_blow: int = -1
var _pc_q: Array[Quaternion] = []      # ... and the one the previous blow ended on, which a blow with `carry` blends out of
var _pc_hips := Vector3.ZERO
var _pc_curl := Vector2.ZERO
var _pc_ok: bool = false
var _full_fk: bool = false
const _LEG_BONES := [16, 17, 19, 20]                  # thigh_l, shin_l, thigh_r, shin_r
const LEG_CHAIN := [0, 1, 16, 17, 18, 19, 20, 21]   # root, pelvis, thigh, shin, foot of each leg
const SOCKET_CHAIN := [0, 1, 2, 3, 4, 5, 11, 12, 13, 14]   # root, pelvis, spines, neck, head, near clavicle, arm, forearm, hand
const SPINE_CHAIN: Array = [0, 1, 2, 3, 4, 5]   # root, pelvis, spine_1, spine_2, neck, head: the flight lead reads the spine
const SOCKET_SET := ["root", "pelvis", "spine_1", "spine_2", "neck", "head", "clavicle_r", "upper_arm_r", "forearm_r", "hand_r"]

var _base: Array[Quaternion] = []
var _base_hips := Vector3.ZERO
var _base_curl := Vector2(0.5, 0.5)
var _tq: Array[Quaternion] = []
var _last_T: float = -1.0
var _cue: Dictionary = {}
var _seq: Dictionary = {}          # a pose sequence of Encounter's step 3 cues (data/anim/waves/step3.*): {id, t0, dur}
var _tb_was: bool = false          # the tumble was rolling at the last solve (the brace of a skid that became one)
var _gc_hold_t0: float = -1.0           # a held ground-contact pose (the brace of a tumble) from this time ...
var _ag_sq: Dictionary = {}            # the agency slice's own sequence (the embed: its own, so a ground contact's sequence at the same tick cannot replace it)
var _lead_w: float = 0.0               # the flight lead (docs 9.23): how hard it is chasing its aim now, and the turn it holds (a world angle added to the sim's own, radians)
var _lead_d: float = 0.0
var _lead_off := Vector3.ZERO           # the shift of the root that goes with the lead's turn this frame: a layer that lays its own pose over that turn takes the shift out with it
var _seq_next: Dictionary = {}          # the sequence that follows `_seq` when it ends (the ceiling's slam, then its rebound)
var _gr: Dictionary = {}                # the clinch's hold read (on_hold): partner, kind, role, grade, side, grips
var _gr_w: float = 0.0                 # the hold's weight now: in over ramp_ticks, out over the same
var _tow_u: float = 0.0                # the moving pair: how far into the drive and tow poses (0 standing, 1 flying)
var _tow_tilt: float = 0.0             # ... and the one lean of the two, radians in the world (positive: the right-hand end up)
var _tow_R := Quaternion.IDENTITY       # the turn this body's last solve carries, about _tow_M (its own space), so a partner can read it upright
var _tow_M := Vector3.ZERO
var _rc: Dictionary = {}                # the recoil exit playing (on_recoil): kind, t0, dur, cfg, seq, the surface's normal
var _fid: String = ""                 # this body's roster id, kept from the ragdoll's tick (for the per-fighter sequences)
var _pre: Dictionary = {}               # the stick's pre-read pose easing in (_pre_layer): pose id, start, last seen, end
var _pre_w: float = 0.0
var _pre_block: bool = false            # a pre-read that lapsed with no request: not drawn again until the stick lets go
var _ack: Dictionary = {}               # the press-tick anticipation playing (on_press_ack): pose, weight, start, hold, end, the hits taken at the start
var _sn: Dictionary = {}                # the snap's dart (on_snap): sequence, the flight's start and end, the pitch, when it was let go
var _sm: Dictionary = {}                # a snap's miss playing (on_snap_miss)
var _ip: Dictionary = {}                # the charge held where he stands (on_charge_place)
var _pin_n: int = -1                     # a planted charge handed into a brawl: the exchange, the side it was drawn on and its hand (b or stick); that exchange's charged blow is drawn on that side
var _pin_side: bool = false
var _pin_kind: String = ""
var _cp: Dictionary = {}                # a charge planted in place (on_charge_plant): when its look comes on, the chamber, how long he has charged, when it was let go
var _sh_w: float = 0.0                 # the brawl's held charged chamber: how much of it is drawn
var _sh_ks: String = ""                # ... and its key set
var _rl: Dictionary = {}                # a brawl blow as the strike layer last drew it (and whether it has landed): if the exchange ends under it, its contact is still drawn
const RISE_OVER: int = 4                  # ticks the rising strike takes from his middle to its full reach, once the hit's freeze is over
const RISE_HOLD: int = 5                  # ... and ticks the reach is held before the return
const ENDER_RISE: Dictionary = {"protagonist": "sn.ender_p", "antihero": "sn.ender_r"}   # a launcher's arm blow as it ends the brawl (a sequence: the hit, then carried up)
const ENDER_KICK: Dictionary = {"protagonist": "pu.su_ball_heave", "antihero": "ru.su_knee"}   # ... and its leg blow (a key set that already reads as a rising strike)
var _ci_back: bool = false              # ... and the body is set back for it rather than the limb folded (not the charged stick's, whose look is brawl-aim's)
var _ci_stl: Array = [0.0, 0.0]          # the step the last solve gave, for the first and the second limb: the next one after the contact may differ by STEP_EASE (`RenderAnim.step_latch`)
var _ci_stl_tc: Array = [-1.0, -1.0]     # the contact time each is for
var _rb_end: float = -1.0                # the end of the last rush beat seen and its length: the braced stop (`_brace_layer`)
var _rb_dur: float = 0.0
var _ci_at_spark: bool = false          # ... and the hit is aimed at the blow's spark, not at a region of him (`_ci_spark`: forward and up from this body, latched on the hit)
var _ci_spark: Vector2 = Vector2.ZERO
var _ci_landed: bool = false            # this tick's contact solve is for such a blow: the point he is hit at is latched, as a styled blow's held beat is
var _str_w: float = 0.0                # the beam struggle's dig-in: how far he is being pushed back (0 to 1), eased
var _str_lead: float = 0.0             # ... and how far he is winning (0 to 1)
var _str_slide: float = 0.0            # ... and how far the drawn body has been dragged back along the ground, in model units
var _gr_gs: float = 0.0               # the grip's grade as drawn, eased a step at a time (five stages)
var _gr_pm_side: int = 0              # which hand the next pummel swims in with (alternates)
var _rv_last: String = ""                # the variant the last blow picked (the next one never does)
var _ar_prev: String = ""                # the state at the last solve (the air recovery watches a launch end)
var _ar_t0: float = -10.0               # when the air recovery began
var _ar_p: float = 0.0                  # how hard he was going (0.3 to 1)
var _ar_side: float = 1.0
var _ar_speed: float = 0.0              # the speed he had in the launch, decaying
var _fw_x := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])   # follow-through: head, upper back, forearms (angle and speed)
var _fw_v := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _fw_vw := Vector2.ZERO
var _fw_have: bool = false
var _fw_src: Dictionary = {}   # the follow-through data the tables below were read from, and the fighter they were read for (`_fw_read`): the data does not change in a match, so a tick reads arrays, not dictionaries
var _fw_fid: String = ""
var _fw_n: int = 0
var _fw_ref0: float = 1.0
var _fw_ref1: float = 1.0
var _fw_scale: float = 1.0
var _fw_damp: float = 1.0
var _fw_force_ref: float = 1.0
var _fw_gx: Array = []
var _fw_gy: Array = []
var _fw_stiff: Array = []
var _fw_dmp: Array = []
var _fw_max: Array = []
var _fw_hit: Array = []
var _fw_bone: Array = []
var _fw_arm: Array = []
var _pop: Dictionary = {}                # the pop phase now (kind, t0, dur, amt, set)
var _pop_pw: Dictionary = {}             # the pop's pose weights, each moved toward its target
var _pop_cap: Dictionary = {}            # the most each pose has been asked for (a ramp is 6 or more ticks from nothing to that)
var _gl_act: float = 0.0               # ground locomotion: how far it is on, eased
var _gl_have: bool = false
var _gl_grounded: bool = true
var _gl_prev_vy: float = 0.0
var _gl_ph: float = 0.0                # the gait's phase, in cycles
var _gl_gw: float = 0.0                # how much gait is on (by speed), eased
var _gl_to_t0: float = -10.0           # the kick-off's start and weight
var _gl_to_p: float = 0.0
var _gl_ld_t0: float = -10.0           # the landing's start, weight, surface row and the way he was going
var _gl_ld_p: float = 0.0
var _gl_ld_row: String = "soil"
var _gl_ld_dir: float = 0.0
var _gl_ld_ticks: float = -1.0         # the landing's own length in ticks, or a step-up's (-1: the landing row's)
var _gl_prev_y: float = 0.0             # his height and place as the last solve read them (the step-up reads a floor's lift from them; nothing is written)
var _gl_prev_x: float = 0.0
var _gl_surface_override: String = ""
var _lo_act: float = 0.0               # flight locomotion: how far it is on (it stands aside while he is busy), eased
var _lo_have: bool = false
var _lo_vf: float = 0.0                # the forward speed at the last solve
var _lo_hd: float = 0.0                # the velocity's heading at the last solve
var _lo_af: float = 0.0                # the forward acceleration, filtered
var _lo_om: float = 0.0                # the heading's turn rate, filtered
var _lo_lean: float = 0.0              # the lean spring's position (1 is the full lean) and speed
var _lo_lv: float = 0.0
var _lo_flare: float = 0.0
var _lo_bank: float = 0.0
var _lo_dash: bool = false
var _lo_dash_t0: float = -10.0
var _ab_last_t: float = -10.0         # when the sim's air brake was last on (a skid landing out of it reads its own pose)
var _ab_on: bool = false                # the sim's air brake is on (an air_brake event)
var _ab_w: float = 0.0                 # the skid's weight now: in over enter_ticks, out over exit_ticks
var _ab_str: float = 0.0               # how hard it is from the deceleration he shows (0 to 1)
var _ab_speed: float = -1.0
var _ab_aim: float = 0.0               # the lean the flight lead is to turn the body to while it brakes (screen radians, against the velocity)
var _lead_vm := Vector2.ZERO           # his velocity as measured over the last sim tick, and where he was
var _lead_px: float = 0.0
var _lead_py: float = 0.0
var _lead_tk: int = -1
var pair_key: String = ""              # the launch-pair fighter this body plays as (data/anim/fighters.json: protagonist, antihero), "" for none (docs/animation/pair-live.md)
var _taunt_last: String = ""           # the last far taunt gesture he played (never the same one twice running)
var _taunt_n: int = 0                  # how many far taunts he has played this match
var _taunt_id: String = ""             # the far taunt gesture playing (his own, or the shared shrug)
var _en_pose: String = ""              # the energy layer's held pose (a charge, a release, a shot into a crater ...), eased in and out like the agency hold
var _en_prev: String = ""              # ... the pose it took over from, crossfaded over 0.08 s
var _en_sw: float = -10.0
var _en_t0: float = -1.0
var _en_t1: float = -1.0               # (-1: open, a charge held until the shot, a cancel or the cap)
var _en_in: float = 0.1
var _en_out: float = 0.15
var _en_w: float = 0.9
var _en_last_bolt: int = -100000       # the tick of his last bolt: a bolt inside the spray gap of it is a spray beat
var _ag_hold: String = ""              # the agency slice's held pose (a knockback, a charge: docs 9.22) from _ag_t0 ...
var _ag_kind: String = ""              # ... of this kind (a key of data/anim/agency.json)
var _ag_t0: float = -1.0
var _ag_t1: float = -1.0               # ... until this time (-1: until the exchange, a fall or the cap ends it)
var _ag_w: float = 0.0
var _ag_in: float = 0.1
var _ag_out: float = 0.15
var _ag_fast: bool = false             # the charge hold was ended by a launch or a fall: it lets go in a few ticks, not in 0.15 s (the lean of a charge does not ride a flight)
var _ls_t0: float = -1.0               # the last stand's window open from this time (the held resolve), -1 when closed ...
var _ls_t1: float = -1.0               # ... and closed at this time (the resolve fades out)
var _intro: Dictionary = {}           # the opening, from the sim's events: {on, fall_t, fall_dur, land_t, stare_t, stare_dur} (seconds on the sim's tick)
var _gc_hold_w: float = 0.5            # how much of the pose the brace is (set when it starts: firmer when slow and unworn, looser when fast and worn)
var _gc_hold_t1: float = -1.0           # ... until this one (-1 while it lasts)
var _stun_prev: int = 0
var _stun_watch: int = 0           # ticks left to see this fighter staggered after a perfect block or a reversal (a DEFLECT staggers nobody)
var _stun_seq: String = ""
var _stun_t0: float = 0.0
var _shove_watch: int = 0          # ticks left to see the burst shove this fighter (a jump in his own speed)
var _shove_vx: float = 0.0
var _reacts: Array = []
var _sx := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _sv := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _spring_dt: float = 0.0
var _spring_bones := PackedInt32Array()
var _lag := PackedFloat32Array()
var _prof: Dictionary = {}
var _part: String = ""                 # the key set playing this frame, "" for none (for tools)
var debug := {"contact_frames": 0, "contact_err_max": 0.0, "parts": 0, "nan": 0, "ik_frames": 0, "gap_max": 0.0, "gap_sum": 0.0, "gap_n": 0, "face_flips": 0, "gaps": [], "notes": [], "blows": 0, "late": 0, "late_notes": [], "variants": {}, "wound_strikes": 0, "wound_bad": 0, "skims": 0, "ground_events": 0, "rd_ticks": 0, "rd_usec": 0, "catches": 0, "slope_frames": 0, "aims": 0, "pre_brace": 0, "near_miss": 0, "guard_kicks": 0, "personality": 0, "feet_usec": 0, "feet_n": 0, "survey": 0, "ko_falls": 0, "leans": 0, "overcommits": 0, "blocked": 0, "turn_steps": 0, "bursts": 0, "brakes": 0, "shocks": 0}

## The facing the mannequin is drawn with (-1 or 1). The sim's `face` can lag a dodge warp or a swap of sides, so this one
## is derived from the opponent in an exchange and from the travel direction otherwise (A2, docs/animation section 9.3).
var vface: float = 1.0
var _face_key: int = -1
var _face_init: bool = false
var _face_want_t: float = -1.0
const IDLE_FAR := 700.0               # an idle fighter farther than this from the opponent relaxes
const FACE_DEAD := 14.0                # closer than this (on the shortest arc) the opponent gives no side
const FACE_HOLD := 0.03                # a new side must hold this long (s) before the turn starts
const TRAVEL_FACE := 250.0             # free of an exchange, faster than this faces the travel direction
const NEAR_LOOK := 900.0               # an idle fighter this close looks at the opponent

# the blow being thrown this frame, for the contact solve: weight, limb, target region, mirror, the defender
# Inertialisation (A2): when the solved pose jumps (a part starts or ends, a cue or a reaction lands, a mirrored key set
# follows its other-side twin), the jump is taken as an offset that decays over a short eased time, so nothing pops and the new
# pose is reached by itself. The offset is dropped on a blow's contact frame, so the contact key stays exact.
var _ia_snap: bool = false              # this solve is an air arrival's fall or stop: its own curves are the easing (no join smoothing)
const AIR_LEGS := ["pelvis", "thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r"]
const INERTIA_JUMP := 0.5              # rad: a bone turning more than this in one solve is a join
const INERTIA_SNAPPY := 0.1            # s, how long a join takes to settle on a snappy fighter
const INERTIA_FLUID := 0.18
var _ip_raw: Array[Quaternion] = []
var _ip_off: Array[Quaternion] = []
var _ip_hraw := Vector3.ZERO
var _ip_hoff := Vector3.ZERO
var _ip_cur: Array[Quaternion] = []
var _ip_hcur := Vector3.ZERO
var _ip_t: float = 0.0
var _ip_acc: float = 0.0              # tick time since the last solve; a hit-stop still lets a join settle, at half speed
var _ip_dur: float = 0.1
var _ip_active: bool = false
var _ip_have: bool = false
var _ip_cos: float = cos(INERTIA_JUMP * 0.5)
# The active ragdoll (overhaul unit A): stepped once per sim tick from the fighter's own state, shown at out_w.
var _rd := AnimRagdoll.new()
var _rd_tier_tk: int = -1000              # the tick the ragdoll's tier and mass were last read
var _rd_flights: int = 0               # RG0: how many flights this body has begun (with the slot and the launch number, the seed of the flail)
var _rd_prev_flying: bool = false
var _rd_rot: float = 0.0                # the body's last turn (the sim's rot): the side of a hit is judged against it
var _rd_have: bool = false
var _rd_vw := Vector2.ZERO              # last tick's world velocity (for the acceleration)
var _rd_prev_state: String = ""
var _wb: Dictionary = {}       # the meeting with a building being drawn (on_wall_hit), {} for none
var _wb_tk: int = 0
var _wb_lean: Dictionary = {}  # the root lean each of these layers is blending towards, followed tick to tick (_wb_lay)
var _wb_brace: float = 0.0     # the curl before a face, eased
var _wb_roof: bool = false     # sliding on a roof last solve
var _wb_off_t: float = -1.0    # ticks since going off a roof's edge, or -1
var _rd_prev_slide: bool = false
var _rd_prev_speed: float = 0.0
var _skim_t0: float = -1.0
var _shape_set: bool = false
var _skip_inertia: bool = false
var _blow_snap: bool = false             # this solve is the snap of a blow into its contact key: the authored jump, not a join to settle
var _lean_id: int = -1                  # the dodge already leaned away from
var _over_id: int = -1                  # the whiff already over-committed on
var _lean_t0: float = -10.0             # sim time of the lean-away, the over-commit and the blocked recoil
var _over_t0: float = -10.0
var _block_t0: float = -10.0
var _bank: float = 0.0                 # roll into a turn (flight overhaul, unit G), smoothed
var _burst_t0: float = -10.0           # a dash start and a stop: when they were seen (sim time)
var _brake_t0: float = -10.0
var _shock_t0: float = -10.0           # a nearby impact: when, and how hard
var _shock_amp: float = 0.0
var _gait_speed: float = 0.0
var _turn_t0: float = -10.0            # a turn-around is a step: when the visual facing last flipped, and to which side
var _turn_dir: float = 1.0
var _stance_prev: int = -1
var _base_r := PackedFloat32Array()
var _hit_w: float = 0.0                 # how much of the fighter's own flinch shape is pulled in after a hit (decays)
var _hit_crum: float = 0.0              # ... and how much of it is the crumple (a heavy blow) rather than the brace (a light one)
var _miss_id: int = -1                  # the last near miss flinched at
var _sp_vw := Vector2.ZERO
var _sp_have: bool = false
var _sp_tilt: float = 0.0   # how far the beat is leant to the ground, eased: rough ground changes its slope faster than a body can
var _sp_rv: float = 0.0   # the speed the ride's shape is read from, eased so a sudden stop does not jump it
var _look_target: float = 0.0
var _look: float = 0.0                 # the head's pitch toward the opponent, smoothed
var _leg_dq: Array[Quaternion] = []
var _leg_tick: int = -10
var _gf_gtick: int = -100
var _gf_gx: float = 0.0
var _gf_g0c: float = 0.0
var _gf_x_valid: bool = false
var _gf_x: float = 0.0
var _gf_face: float = 1.0
var _gf_tick: int = -100
var _gf_g0: float = 0.0
var _gf_dF: float = 0.0
var _gf_dB: float = 0.0
var _gf_sl: float = 0.0
var _foot_w: float = 0.0               # how much the feet are placed on a slope now (eases in and out)
var _foot_shift: float = 0.0           # the pelvis shift of the last placement (for tools)
var _foot_dh := Vector2.ZERO           # the ground under each foot relative to under him (for tools)
var _skid_pitch: float = 0.0
var _hit_n: int = 0                     # hits taken (the variant hash)
var _stop_pk: float = 0.0                # the longest hit-stop seen in this freeze, in seconds (the shake scales by its weight)
var _shake_t0: float = -10.0            # sim time of the last blow that carried no hit-stop of its own (a mash's later blows): the drawn-only shake keyed to the contact
var _shake_k: float = 0.0               # its strength, 0 to 1 of the profile's shiver
var _hit_free: float = 0.0              # how loose a hit leaves the limbs; decays, slower with wear
var layers: String = ""                # tools: which layers shaped this frame (set only with debug_checks)
var _rushing: bool = false
var _contact_now: bool = false
# Battle damage (rule-of-cool feature 1), read from the wounds state the sim already has: how worn the fighter is (breathing),
# how close to the brink (the stagger and the sagging stance), and whether the arms or the legs are broken (one arm hangs, one
# leg is favoured; which one is a hash of the fighter's slot, since the sim keeps no side).
var _worn: float = 0.0
var _brinkp: float = 0.0
var audit: Dictionary = {}               # joint audit (RenderAnim.joint_audit): stage -> the violations found there (A before the contact solve, B after it, C after the ragdoll, D after every layer)
var _arm_broken: bool = false
var _leg_broken: bool = false
var _hang_right: bool = false
var _leg_right: bool = false
var _form: Dictionary = {}           # the running transformation: {t0, version}
var _seen_tc: int = -1
var _cx_n: int = -1                  # the parried exchange whose parry time is remembered
var _cx_t: float = 0.0               # ... its exchange time when the parry was first seen
var _tc_left: float = -1.0            # seconds to the next blow's contact, -1 when none is coming
var _ci_w: float = 0.0
var _ci_out: bool = false              # the contact solve is the last blow's, letting go as the next wind-up starts: the body's lunge and step only, the limb is the new pose's
var _co_w: float = 0.0                 # the last blow's contact-solve weight, and when it was last in force
var _co_T: float = -10.0
var _co_age: float = 0.0
var _co_ok: bool = false               # the last blow is one the follow-through lists: only its handover is eased
var _ci_wb: float = 0.0               # the contact solve's weight for the body (the lunge and the step): a listed blow's leads the limb's, which lands on the contact tick
var _ci_limb: String = "hand_r"
var _ci_target: String = "chest"
var _ci_side: bool = false
var _ci_limb2: String = ""             # a second striking limb of a two-limb blow (a key set's limb2), or ""
var _ci_step: float = -1.0              # the key set's own step-in limit (model units), or -1 for the limb's default in sockets.json
var launcher: Dictionary = {}              # the launcher's signal (cue launcher_open): {role: "target" or "actor", n: the tick the stagger ends, text: the stagger's kind, T}; empty once it closes
var windup_cue: Dictionary = {}            # the last `windup` cue (text start or end): {text, source, dur, n, k, T}: what the sim says this fighter's wind-up is and how it ended
var miss_cue: Dictionary = {}              # the last `miss` cue: {text, n (the ticks he is open), T}
var energy_cue: Dictionary = {}            # the last energy_reach or energy_land cue: {kind, text, x, y, k, T}
var double_cue: Dictionary = {}            # the last double_hit cue: {n (the tick the two blows land), bits (who is hit), T}
var hold_coil: float = 0.0               # how far a held heavy has loaded beyond its own wind-up (0 to 1; the tools and VFX read it)
var _held_ks: String = ""                # the wound blow whose wind-up was last drawn (key set, mirrored side, style): what a hold past its landing keeps showing
var _held_side: bool = false
var _held_style: String = ""
var armoured: bool = false               # a heavy is winding or charging in him: set by the dispatch just before a hit (a light barely moves him)
var charge_full_t: float = -1.0          # the time of the charge's flash (cue charge_full): the held coil trembles from there
var depth_on: bool = false               # a match with depth on (S.depthOn): everything below is 0 and idle without it
var depth_yaw: float = 0.0               # the body's turn about the vertical (radians, eased): positive turns his front toward the camera, toward the rival's depth, so the line reads as an angle; Rendering turns the body by it (AnimBody.set_yaw)
var depth_line: float = 0.0              # the pair's line from the street, in degrees (positive: the rival is nearer the camera)
var depth_vz: float = 0.0                # his speed in depth, units a tick (positive: toward the camera)
var _dz_prev: float = 0.0
var _dz_tick: int = -1
var _stride: float = 0.0                 # footfall phase of a step in depth
var waiting_kind: String = ""            # what a body that is in the fight and not the partner is doing (circle, guard, step_in, settle, flinch); "" with two bodies or in his own exchange
var _chase_t: float = -1.0
var _row_cache: Dictionary = {}          # a style's row as this fighter plays it (`_style_row`), by style
var _pin_until: float = -1.0             # the time the plain light's pin on the rival ends (its contact plus the pin): read by the rival's hit, which hangs for the rest of it
var hand_shine: float = 0.0              # the striking hand's shine while a held hit's window is open (0 to 1; VFX and Rendering draw it) and which limb
var hand_shine_limb: String = ""
var tech_cue: float = -1.0               # the time of the last air tech (cue `tech`)
var chase_state: String = ""             # "", start, blow, end: the chase's cue (cue `chase`), for the body and for VFX
var _won_T: float = -1.0e9             # when he won it (kept after the note is gone, so the arm stays down)
var _won: Dictionary = {}               # a struggle he has just won with its blast: the firing pose stays out {t0, tick, pose, alpha, rest: [left stick, right stick] seen at rest since} (_won_layer)
var cast: Dictionary = {}                # the beam being cast now: {state: charge or fire, pose, w, bone} (the beam layer's own pose; `cast_origin()` is where it leaves); empty when none
var chase_n: int = 0                     # the number of the chase's blow now (1 to 6, from the cue's `k`)
var chase_tick: int = 0                  # the contact tick of the last `blow` or `arrive` (the cue's `n`, an absolute tick)
var _chase_arrived_t: float = -1.0       # the time of the `arrive` cue: the dive eases out over 4 ticks after it
var interject: Dictionary = {}           # a ring guard's interjection, from its windup cue: {land, dur}
var _cash_in_now: bool = false
var _mr_blow: int = -1                   # the march's memory: the blow being drawn, the contact of this one and of the one before
var _mr_cur_tc: float = -1.0
var _mr_prev_tc: float = -1.0
var press_lean: float = 0.0              # the mash's forward lean this solve (radians; debug and tests)
var _sl_prev: Array = []                 # the free arm's last drawn upper-arm and forearm rotations (`_free_arm_slew`)
var _sl_have: bool = false
var _wing_w: Array = [0.0, 0.0]          # how far each free arm is drawn to the guard now (`_free_arm_slew`)
var press_bob: float = 0.0               # the mash's beat this solve: how far the pelvis is dipped on the blow (units; debug and tests)
var march_w: float = 0.0                 # the mashed heavy's footfall pulse this solve (0 to 1; debug and tests)
var dig_w: float = 0.0                   # the held X's dig-in weight this solve (debug and tests)
var _held_t: float = -1.0e9             # the last time Pile-On's held X had its flurry running (DirHorde H_N 2 on), so the dig-in holds between blows
var burst_set: float = 0.0               # how far the burst's set pose is laid over the body this tick (0 to 0.9; VFX and the tools read it)
var _ci_step_k: float = 1.0                # the share of that step a medium on 12 ticks takes (Combat's w6: a half step)
var _ci_opp = null
var _ci_tc: float = 0.0
var _ci_dmg: float = 0.0
var _gap_tc: float = -1.0
var _recoil_y: float = 0.0
var _recoil_x: float = 0.0
var _step_x: float = 0.0               # the step-in a blow takes toward a defender beyond the arm and the hips' lunge


func _init(slot_: int) -> void:
	slot = slot_
	gslot = slot_
	_hang_right = (_hash(slot_, 11, 3) & 1) == 0
	_leg_right = (_hash(slot_, 12, 5) & 1) == 0
	q = AnimPose.identity_q()
	_base = AnimPose.identity_q()
	_tq = AnimPose.identity_q()
	gq.resize(AnimRig.N)
	gp.resize(AnimRig.N)
	for nm in ["x_pack", "x_sash_a1", "x_sash_a2", "x_sash_b1", "x_sash_b2"]:
		_spring_bones.append(AnimRig.index[nm])
	_lag.resize(AnimRig.N)


# ------------------------------------------------------------------ events (called once a tick by RenderAnim)

func on_tick(dt: float, frozen: bool, S: SimState = null, f = null) -> void:
	_spring_dt += dt * (0.1 if frozen else 1.0)
	if _fin_on != "" and not _fin_stop and not _fin_q.is_empty():
		_fin_blend += 1
	if _fin_on != "" and _fin_stop and f != null:
		if _fin_struck(f):
			_fin_on = ""
			_fin_stop = false
		elif not DirFinish.holding(f):
			if _fin_freed(f) or (_fin_body >= 0 and DirFinish.held(S.fighters[_fin_body])):   # broke off: the body waits out its own tick
				_fin_on = ""
				_fin_stop = false
			else:
				on_finish_leave(S, f)
	elif _fin_on != "" and not frozen and f != null:   # the hold's clock runs on live ticks, so a hit's freeze does not eat it
		_fin_age += 1
		if _fin_struck(f):
			_fin_on = ""
		elif _fin_cut >= 0:
			_fin_cut += 1
		elif _fin_acted(f, AnimData.horde.get("finish", {})):
			_fin_cut = 0
	_ip_acc += dt * (0.5 if frozen else 1.0)
	if S != null and f != null:
		update_face(S, f)   # the facing is decided once per sim tick too, so everything keyed on it replays
		_wound_read(f)   # the wear is read on the tick too (it was read at solve time, so at two ticks a frame the first tick stepped the ragdoll on the last tick's wear)
		# a stagger with no cue of its own (the 12 ticks a blocked string leaves its attacker, the loser of a finisher's set-up): a short one
		var sn: int = int(f.stunTicks)
		if sn > 0 and _stun_prev == 0 and RenderAnim.step3_cues and _seq.is_empty() and _stun_watch == 0 and f.state == "free" and AnimData.entries.has("s3.stagger_short"):
			_seq = {"id": "s3.stagger_short", "t0": S.T, "dur": clampf(float(sn), 8.0, 30.0) / 60.0}
			debug["step3"] = int(debug.get("step3", 0)) + 1
		_stun_prev = sn
		if _stun_watch > 0:
			_stun_watch -= 1
			if S.T - _stag_t0 < 0.5:
				_stun_watch = 0   # the stagger cue has played it, fitted to its ticks: the watch yields
			elif int(f.stunTicks) > 0 and AnimData.entries.has(_stun_seq):
				_seq = {"id": _stun_seq, "t0": _stun_t0, "dur": float(AnimData.entries[_stun_seq].dur) / 60.0}
				debug["step3"] = int(debug.get("step3", 0)) + 1
				_stun_watch = 0
		if _shove_watch > 0:
			_shove_watch -= 1
			if absf(f.vx - _shove_vx) > 250.0 and AnimData.cue_map.has("burst") and AnimData.entries.has(String(AnimData.cue_map.burst.get("other_if_shoved", ""))):
				var sid2: String = String(AnimData.cue_map.burst.other_if_shoved)
				_seq = {"id": sid2, "t0": S.T, "dur": float(AnimData.entries[sid2].dur) / 60.0}
				_shove_watch = 0
		# a change of stance kicks the arms toward the new guard on the tick it happens (it was read at solve time, so a change on an odd tick
		# came a tick late at two ticks a frame and the ragdoll state differed)
		var st_now: int = clampi(int(f.stance), 0, 3)
		if _stance_prev != st_now:
			if _stance_prev >= 0 and RenderAnim.layer("transitions"):
				_stance_kick(_stance_prev, st_now)
			_stance_prev = st_now
		_spring_tick(S, f, dt, frozen)
		_follow_tick(S, f, dt, frozen)
		if not frozen:
			_rd_tick(S, f, dt)
			if RenderAnim.layer("look"):
				_look_tick(S, f, dt)


## A crater was dug near him (the sim's crater event): a hover shudders and the arms start; amp 0 to 1 from the energy and the distance.
func on_shock(T: float, amp: float) -> void:
	if amp <= 0.02:
		return
	_shock_t0 = T
	_shock_amp = minf(1.0, _shock_amp * exp(-(T - _shock_t0) / 0.5) + amp)
	var a: float = _rd_amp() * amp
	_rd.kick(2, 4.0 * a)
	_rd.kick(5, 4.0 * a)
	_rd.kick(1, -2.0 * a)
	_rd.out_w = 1.0
	debug["shocks"] += 1


## A launched fighter skipped off water (the sim's skim event): the body arches and flares for an instant.
func on_skim(T: float, spd: float) -> void:
	_skim_t0 = T
	var amp: float = _rd_amp()
	_rd.kick(0, 5.0 * amp)
	_rd.kick(1, 6.0 * amp)
	_rd.kick(2, -4.0 * amp)
	_rd.kick(5, -4.0 * amp)
	debug["skims"] += 1


## World's ground-contact events (left_ground, bounce, land, tumble_end; docs/world/ground-contact.md section 4). They plug
## into the same body: a bounce whips it by the normal speed, a slam or a skid folds it, the end of a tumble lets it go.
## The agency slice's events (data/anim/agency.json): a knockback holds a pose for as long as he is sent back, the embed plays its sequence over the held-down
## ticks, the far taunt a shrug over the flight, the charges a held flight pose until the exchange starts; a feint peels off (docs/director/agency-slice-3.md).
func on_agency(kind: String, T: float, e: Dictionary) -> void:
	var A: Dictionary = AnimData.agency
	if not RenderAnim.agency_poses or A.is_empty():
		return
	var wt: float = 0.6 if RenderAnim.reduced_motion else 1.0
	# the cues that end a taunt (his dodge cut it, it was answered, it took off into a charge) or a charge (the dodge-cancel, a meeting in the middle) at once
	if A.get("taunt", {}).get("cut_kinds", []).has(kind) and _is_taunt(String(_seq.get("id", ""))):
		_seq = {}
	if A.get("charge", {}).get("end_kinds", []).has(kind) and _ag_kind.begins_with("charge_") and _ag_t1 < 0.0:
		_ag_t1 = T
		return
	match kind:
		"knockback":
			var kk: Dictionary = A.get("knockback", {}).get(String(e.get("kind", "slideShort")), {})
			if kk.is_empty() or not AnimData.pose_exists(String(kk.hold)):
				return
			_ag_hold = String(kk.hold)
			_ag_fast = false
			_ag_kind = "knockback"
			_ag_t0 = T
			_ag_t1 = T + clampf(float(e.get("dur", 0.5)), 0.1, 3.0)
			_ag_w = float(kk.weight) * wt
			_ag_in = float(kk.get("in", 0.08))
			_ag_out = float(kk.get("out", 0.15))
			debug["agency"] = int(debug.get("agency", 0)) + 1
		"embed":
			var em: Dictionary = A.get("embed", {})
			if AnimData.entries.has(String(em.get("seq", ""))):
				# starts after the landing's own bounce (the first tenth of a second), and runs to the end of the held-down time
				var dur: float = maxf(float(e.get("dur", 1.0)) - 0.12, 0.3)
				_ag_sq = {"id": String(em.seq), "t0": T + 0.12, "dur": dur, "wt": float(em.get("weight", 1.0)) * wt}
				debug["agency"] = int(debug.get("agency", 0)) + 1
		"taunt_start":
			var tn: Dictionary = A.get("taunt", {})
			var tid: String = String(tn.get("seq", ""))
			var gest: Array = AnimData.pair.get("roles", {}).get(pair_key, {}).get("taunts", []) if (RenderAnim.pair_live and pair_key != "") else []
			if not gest.is_empty():   # his own far taunts (docs/animation/pair-live.md): the first of a stand-off is his first gesture; after that one he may use, by a hash of the tick, never the same twice running
				var air: bool = bool(e.get("air", false))
				var first: String = String(AnimData.pair.get("roles", {}).get(pair_key, {}).get("taunt_first", ""))
				var gid: String = ""
				if first != "" and _taunt_n == 0 and not bool(e.get("traded", true)) and AnimData.entries.has(first):
					gid = first
				else:
					var elig: Array = []
					for g in gest:
						var gate: String = String(AnimData.entries.get(String(g), {}).get("_gate", ""))
						if (gate == "ground" and air) or (gate == "air" and not air) or (String(g) == _taunt_last and gest.size() > 1):
							continue
						elig.append(String(g))
					if not elig.is_empty():
						gid = String(elig[_hash(int(T * 60.0), slot, 29) % elig.size()])
				if gid != "" and AnimData.entries.has(gid):
					tid = gid
					_taunt_last = gid
					_taunt_n += 1
			if AnimData.entries.has(tid):
				_taunt_id = tid
				_seq = {"id": tid, "t0": T, "dur": float(AnimData.entries[tid].dur) / 60.0, "wt": float(tn.get("weight", 0.7)) * wt}
				debug["agency"] = int(debug.get("agency", 0)) + 1
		"charge_light", "charge_heavy", "charge_feint":
			if not _ip.is_empty() and float(_ip.end) < 0.0:
				_ip.end = T   # the charge held in place flies in, or is let go
				if kind == "charge_feint":
					return    # it never flew: there is nothing to peel off
			var which: String = kind.substr(7)
			var cc: Dictionary = A.get("charge", {}).get(which, {})
			if cc.is_empty() or not AnimData.pose_exists(String(cc.hold)):
				return
			_ag_hold = String(cc.hold)
			_ag_fast = false
			_ag_kind = "charge_" + which
			_ag_t0 = T
			_ag_t1 = (T + float(cc.ticks) / 60.0) if cc.has("ticks") else -1.0
			_ag_w = float(cc.weight) * wt
			_ag_in = float(cc.get("in", 0.1))
			_ag_out = float(cc.get("out", 0.15))
			debug["agency"] = int(debug.get("agency", 0)) + 1


## Recoil exits and ricochets (docs/combat/choreography-feel.md sections 1 and 2; data/anim/recoil.json). Encounter's cue `recoil` names the kind and the landing tick: the shapes of the body play as a sequence in the body's own frame
## and this layer turns the whole body over about its middle, lifts it along an arc and lands it. The sim's knock-back is the path; the layer only turns and lifts the drawn body, and never moves a position.
func on_recoil(kind: String, ticks: int, T: float, nx: float = 0.0, ny: float = 1.0) -> void:
	var R: Dictionary = AnimData.recoil
	if R.is_empty() or not RenderAnim.recoil_flips or ticks < 4:
		return
	var cfg: Dictionary = R.get("kinds", {}).get(kind, {})
	if cfg.is_empty():
		return
	var seq: String = String(R.get("fighters", {}).get(_fid, {}).get(kind, cfg.get("seq", "")))
	if not AnimData.entries.has(seq):
		return
	_rc = {"kind": kind, "t0": T, "dur": float(ticks) * DT, "cfg": cfg, "seq": seq, "nx": nx, "ny": ny}
	_rd.out_w = 1.0
	debug["recoils"] = int(debug.get("recoils", 0)) + 1


## True while an exit is drawn (the lead layer stands aside, the lead scan reads it).
func recoiling() -> bool:
	return not _rc.is_empty()


func _recoil_layer(S: SimState, f, dt: float) -> void:
	if _rc.is_empty():
		return
	var R: Dictionary = AnimData.recoil
	var T: float = S.T
	var u: float = (T - float(_rc.t0)) / maxf(float(_rc.dur), 0.001)
	if u >= 1.0 or R.is_empty() or not RenderAnim.recoil_flips:
		_rc = {}
		return
	u = clampf(u, 0.0, 1.0)
	var cfg: Dictionary = _rc.cfg
	_entry_layer(float(_rc.t0), float(_rc.dur), String(_rc.seq), T, DT, 1.0, true)
	var turns: float = float(cfg.get("turns", 0.0))
	var phi: float = 0.0
	var arc: float = float(cfg.get("arc", 0.0))
	if RenderAnim.reduced_motion:
		turns = 0.0
		arc *= 0.4
	if turns > 0.0:
		# a back flip: the head goes back first (the model's own positive turn about z), eased in and out so the take-off and the landing are slow and the middle quick
		phi = turns * TAU * smoothstep(0.0, 1.0, u)
	elif cfg.has("plant") and not RenderAnim.reduced_motion:
		# a ricochet: the body turns so its feet face the surface along the normal (the surface's normal points out toward him), then springs back upright
		var pl: float = float(cfg.plant)
		var nx: float = float(_rc.nx)
		var ny: float = float(_rc.ny)
		var to: float = atan2(-nx, ny) * vface * 1.2
		phi = to * (smoothstep(0.0, pl, u) - smoothstep(pl + 0.08, 1.0, u))
	var py: float = float(R.get("pivot_y", 34.0))
	if absf(phi) > 0.0005:
		q[0] = Quaternion(Vector3(0, 0, 1), phi) * q[0]
		root_off += Vector3(py * sin(phi), py * (1.0 - cos(phi)), 0.0)
	root_off.y += arc * sin(PI * u)
	_lead_d = 0.0
	_lead_w = 0.0


## The press-tick anticipation (docs/animation/press-ack.md; data/anim/press_ack.json). A player's press that has to wait (a cooldown after an exchange) is acknowledged by the sim on its own tick (Encounter's cue press_ack,
## text queued): the body commits at once, the first frames of a wind-up mixed over the idle stance at a part weight, and hands over to the real wind-up when the exchange starts. It carries no information the sim doesn't
## (nothing is drawn on the fighters): the lean, the weight shifted forward or sunk, the shoulder turning in.
func on_press_ack(cell: String, n: int, wait: int, T: float) -> void:
	var A: Dictionary = AnimData.press_ack
	if A.is_empty() or not RenderAnim.press_ack:
		return
	if wait >= 0 and wait < int(A.get("min_wait", 3)):
		return   # the exchange starts before it could read
	var cfg: Dictionary = A.get("cells", {}).get(cell, {})
	if cfg.is_empty():
		return
	var id: String = String(A.get("fighters", {}).get(_fid, {}).get(cell, cfg.get("pose", "")))
	if not AnimData.pose_exists(id):
		return
	var hold_ticks: int = wait if wait >= 0 else int(A.get("max_ticks", 36))
	_ack = {"pose": id, "w": float(cfg.get("w", 0.6)), "t0": T, "hold": float(hold_ticks) * DT, "end": -1.0, "hits": _hit_n, "wind": float(windup_cue.get("T", -10.0))}
	debug["acks"] = int(debug.get("acks", 0)) + 1


## A beam fired from up close throws the other fighter back to the stand-off (Encounter's cue `beam_shove`, on the one thrown; no damage, no stun, he keeps his hands): the sim slides him over `dur` seconds and this is the body,
## the fit sequence `sv.shove` (docs/animation/beam-shove.md): thrown back at first, then digging in with the forearms up and the weight low, then up out of it as the slide ends. Reduced motion scales it by 0.6.
func on_beam_shove(T: float, dur: float) -> void:
	if not RenderAnim.beam_shove or not AnimData.entries.has("sv.shove"):
		return
	_seq = {"id": "sv.shove", "t0": T, "dur": clampf(dur, 0.1, 0.8), "wt": 0.6 if RenderAnim.reduced_motion else 1.0, "fit": true}
	debug["beam_shoves"] = int(debug.get("beam_shoves", 0)) + 1


## The mid-band lunge's wind-up crouch (docs/animation/lunge-crouch.md; data/anim/press_ack.json `lunge`). The sim reacts to a press from 225 units or more on the press tick (a rush event, the cue lunge_light or lunge_heavy with `amount` the
## wind-up's ticks, press_ack started) and the body moves only when the wind-up ends: light 6 ticks, heavy 10, and 10 for the return from a send. No pose drew that crouch. Here the cell's pose (the press-ack's, the fighter's own) deepens over
## the cue's own ticks and is let go over `exit_ticks` as the travel starts (the layer ends when the rush begins), so the body hands over to the lunge with no snap. A shorter wind-up than 6 ticks is drawn over 6 (the crouch overlaps the travel's first ticks, handed over by the exit ramp: the snappy profile solves on twos, so a ramp under 6 reads as a snap); under 3 ticks nothing is drawn.
func on_lunge_crouch(weight: String, wind: int, T: float) -> void:
	var A: Dictionary = AnimData.press_ack
	if A.is_empty() or not RenderAnim.press_ack or wind < 3:
		return
	var L: Dictionary = A.get("lunge", {}).get(weight, {})
	if L.is_empty():
		return
	var cell: String = String(L.get("cell", "x"))
	var id: String = String(A.get("fighters", {}).get(_fid, {}).get(cell, A.get("cells", {}).get(cell, {}).get("pose", "")))
	if not AnimData.pose_exists(id):
		return
	_ack = {"pose": id, "w": float(L.get("w", 0.9)), "t0": T, "hold": float(wind) * DT, "enter": float(maxi(wind, 6)) * DT, "end": -1.0, "hits": _hit_n, "wind": float(windup_cue.get("T", -10.0)), "lunge": true}
	debug["lunge_crouches"] = int(debug.get("lunge_crouches", 0)) + 1


## The snap on the gravity well (docs/animation/snap-poses.md; data/anim/agency.json `snap`, `snap_miss`, `in_place`; wave snap1). Encounter's lunge cue marked `snap` (source) starts the DART: after the cue's crouch the
## body goes behind its lead forearm for the flight's ticks, pitched along the line to where the rush is taking him. `snap_miss` (text commit, drift or escape) plays how it failed, on his own body. `charge_in_place`
## holds the taunting set that sinks into a coil until the charge flies in (charge_light or charge_heavy), is let go (charge_feint) or something takes him. All of it is read; nothing is written to the sim. With the well
## off no such cue arrives and none of this runs. Ramps are 6 ticks or more (the snappy profile solves on twos).
const SN_LOADED_ARM: Array = ["clavicle_r", "upper_arm_r", "forearm_r", "hand_r"]


func _snap_id(block: Dictionary) -> String:
	var m: Dictionary = block.get("fighters", block)
	return String(m.get(pair_key, m.get("antihero", "")))


func on_snap(wind: int, out: int, T: float) -> void:
	var C: Dictionary = AnimData.agency.get("snap", {})
	if C.is_empty() or not RenderAnim.snap_poses or out < 1 or not AnimData.entries.has(_snap_id(C)):
		return
	_sm = {}
	_sn = {"id": _snap_id(C), "t0": T + float(wind) * DT, "t1": T + float(wind + out) * DT, "end": -1.0, "phi": 0.0, "hits": _hit_n}
	debug["snaps"] = int(debug.get("snaps", 0)) + 1


func on_snap_miss(text: String, T: float) -> void:
	var C: Dictionary = AnimData.agency.get("snap_miss", {})
	if not _sn.is_empty() and float(_sn.end) < 0.0:
		_sn.end = T
	var id: String = _snap_id(C.get(text, C.get("drift", {}))) if not C.is_empty() else ""
	if not RenderAnim.snap_poses or not AnimData.entries.has(id):
		return
	_sm = {"id": id, "text": text, "t0": T, "dur": float(AnimData.entries[id].dur) * DT, "end": -1.0, "hits": _hit_n, "wind": float(windup_cue.get("T", -10.0))}
	debug["snap_miss_" + text] = int(debug.get("snap_miss_" + text, 0)) + 1


func on_charge_place(T: float) -> void:
	var C: Dictionary = AnimData.agency.get("in_place", {})
	if C.is_empty() or not RenderAnim.snap_poses or not AnimData.entries.has(_snap_id(C)):
		return
	_sm = {}
	_ip = {"id": _snap_id(C), "t0": T, "end": -1.0, "hits": _hit_n}
	debug["charges_in_place"] = int(debug.get("charges_in_place", 0)) + 1


## True when something has taken him from what he was doing: a blow, a state that draws itself, an approach or an exchange.
func _snap_taken(S: SimState, f, hits: int) -> bool:
	var st: String = f.state
	return _hit_n != hits or st == "launched" or st == "down" or st == "dropped" or st == "locked" or _en_busy(S, f)


func _snap_layer(S: SimState, f, dt: float) -> void:
	if _sn.is_empty() and _sm.is_empty() and _ip.is_empty():
		return
	if not RenderAnim.snap_poses:
		_sn = {}
		_sm = {}
		_ip = {}
		return
	var T: float = S.T
	var calm: float = 0.6 if RenderAnim.reduced_motion else 1.0
	if not _sn.is_empty():
		_dart_step(S, f, T, dt, calm)
	if not _sm.is_empty():
		_miss_step(S, f, T, calm)
	if not _ip.is_empty():
		_place_step(S, f, T, calm)


## A sequence's poses blended by `ks` (one per phase after the first, 0 to 1), then the whole laid over what the body is doing at weight w. The strike entries' own blend between phases is near instant; these are reactions and a held coil.
func _soft_mix(ph: Array, ks: Array, w: float, keep: Array = [], mirrored: bool = false) -> void:
	if w <= 0.001:
		return
	var base_q: Array[Quaternion] = q.duplicate()
	var base_h: Vector3 = hips
	var base_c: Vector2 = curl
	_mix_pose(AnimData.pose(String(ph[0].pose), mirrored), 1.0)
	for i in range(1, ph.size()):
		var k: float = float(ks[i - 1])
		if k > 0.001:
			_mix_pose(AnimData.pose(String(ph[i].pose), mirrored), minf(k, 1.0))
	var first: AnimPose = AnimData.pose(String(ph[0].pose), mirrored)
	for bn in keep:
		var bone: String = String(bn).trim_suffix("_r") + "_l" if mirrored else String(bn)
		q[AnimRig.index[bone]] = first.q[AnimRig.index[bone]]   # these bones stay as the first pose has them: they ride the trunk
	if w < 0.999:
		for i in range(AnimRig.N):
			q[i] = base_q[i].slerp(q[i], w)
		hips = base_h.lerp(hips, w)
		curl = base_c.lerp(curl, w)


func _dart_step(S: SimState, f, T: float, dt: float, calm: float) -> void:
	var C: Dictionary = AnimData.agency.get("snap", {})
	var t: float = T - float(_sn.t0)
	if t < 0.0:
		if _snap_taken(S, f, int(_sn.hits)):
			_sn = {}
		return   # the crouch: the lunge's own (on_lunge_crouch)
	if float(_sn.end) < 0.0 and (_snap_taken(S, f, int(_sn.hits)) or (t > 3.0 * DT and f.rush == null) or T > float(_sn.t1) + 0.25):
		_sn.end = T
	var w: float = smoothstep(0.0, maxf(float(C.get("in_ticks", 6)), 6.0) * DT, t)
	if float(_sn.end) >= 0.0:
		var x: float = (T - float(_sn.end)) / (maxf(float(C.get("out_ticks", 6)), 6.0) * DT)
		if x >= 1.0:
			_sn = {}
			return
		w *= 1.0 - smoothstep(0.0, 1.0, x)
	w *= float(C.get("weight", 0.9)) * calm
	var ph: Array = AnimData.entries[String(_sn.id)].phases
	var push: float = float(ph[0].get("ticks", 6)) * DT
	_soft_mix(ph, [smoothstep(push - 3.0 * DT, push + 5.0 * DT, t)], w)
	# the pitch along the line: where the rush is taking him, read, never written
	var r = f.rush
	if r != null and float(_sn.end) < 0.0:
		var dx: float = SimWrap.sdx(f.x, (r.tgt.x + r.off) if r.tgt != null else r.px)
		var dy: float = (r.tgt.y if r.tgt != null else r.py) - f.y
		if dx * dx + dy * dy > 150.0 * 150.0:   # close to the end the line's angle jumps: the last one is kept
			var top: float = deg_to_rad(float(C.get("pitch_max_deg", 50.0)))
			_sn.phi = clampf(atan2(dy, absf(dx)), -top, top)
	var phi: float = float(_sn.phi) * w
	if absf(phi) > 0.001:
		var py: float = FighterView.PIVOT_Y
		q[0] = Quaternion(Vector3(0, 0, 1), phi) * q[0]
		root_off += Vector3(py * sin(phi), py * (1.0 - cos(phi)), 0.0)


func _miss_step(S: SimState, f, T: float, calm: float) -> void:
	var C: Dictionary = AnimData.agency.get("snap_miss", {})
	var t: float = T - float(_sm.t0)
	var out: float = maxf(float(C.get("out_ticks", 6)), 6.0) * DT
	if float(_sm.end) < 0.0:
		# no punish window: he is free at once, so whatever he does next takes over
		if _snap_taken(S, f, int(_sm.hits)) or f.rush != null or float(windup_cue.get("T", -10.0)) > float(_sm.wind) or not _ack.is_empty() or f.beamCharge != null \
				or (t > 4.0 * DT and _lead_measure(S, f).length() > float(C.get("cut_speed", 900.0))) or t >= float(_sm.dur) - out:
			_sm.end = T
	var w: float = float(C.get("weight", 1.0)) * calm * smoothstep(0.0, 8.0 * DT, t)
	if float(_sm.end) >= 0.0:
		var x: float = (T - float(_sm.end)) / out
		if x >= 1.0:
			_sm = {}
			return
		w *= 1.0 - smoothstep(0.0, 1.0, x)
	var ph: Array = AnimData.entries[String(_sm.id)].phases
	var at: float = 0.0
	var ks: Array = []
	for i in range(ph.size() - 1):
		at += float(ph[i].get("ticks", 8)) * DT
		ks.append(smoothstep(at - 4.0 * DT, at + 4.0 * DT, t))
	_soft_mix(ph, ks, w)


func _place_step(S: SimState, f, T: float, calm: float) -> void:
	var C: Dictionary = AnimData.agency.get("in_place", {})
	var t: float = T - float(_ip.t0)
	if float(_ip.end) < 0.0 and (_snap_taken(S, f, int(_ip.hits)) or f.rush != null or f.stunTicks > 0 or f.state == "charging" or t > float(C.get("max_ticks", 600)) * DT):
		_ip.end = T
	var w: float = smoothstep(0.0, maxf(float(C.get("in_ticks", 8)), 6.0) * DT, t)
	if float(_ip.end) >= 0.0:
		var x: float = (T - float(_ip.end)) / (maxf(float(C.get("out_ticks", 8)), 6.0) * DT)
		if x >= 1.0:
			_ip = {}
			return
		w *= 1.0 - smoothstep(0.0, 1.0, x)
	w *= float(C.get("weight", 0.95)) * calm
	var ph: Array = AnimData.entries[String(_ip.id)].phases
	var set_t: float = float(ph[0].get("ticks", 14)) * DT
	var k: float = smoothstep(set_t, float(AnimData.entries[String(_ip.id)].dur) * DT, t)   # the taunt, then he sinks into the coil
	_soft_mix(ph, [k], w, SN_LOADED_ARM)   # the loaded arm stays cocked as the taunt had it: blending to another solve of it swung the hand down past the hip
	if k >= 1.0 and not RenderAnim.reduced_motion:
		hips.y += sin(t * 11.0) * float(C.get("breathe", 0.6))   # the coil pumps while it waits


## The charge planted in place (docs/animation/charge-plant.md; data/anim/agency.json `charge_plant`; Game Design, grab-and-charges.md 2d). Encounter's cue `charge_plant` (text b or stick) comes on the tick he plants. The look
## waits `delay_ticks` (4: the ticks Controls holds the pulse for), the lunge's crouch held under it, so a slow tap let go by then never shows a charge. Then a held start: the chamber of the blow he is winding
## (B: the held coil of the charge in place; the stick: its charged piece's chamber for the direction as it is now, loading by the heavy's own hold row), on the charge's clock, and trembling once it is full. It lasts as long as the sim says he charges in place
## (DirBrawl.inPlace): let go or taken into a brawl, it gives way over `out_ticks`; dropped or lost (a stagger, a dodge, a guard, a burst, a grab), over `cut_ticks`. Read only. With grabCharge off the cue is never sent.
## Source `carried`: a charge that outlived its brawl. It never stopped, so it shows at once: from the pose drawn last, over `in_ticks`, on the side the brawl drew it.
func on_charge_plant(text: String, T: float, source: String = "") -> void:
	var C: Dictionary = AnimData.agency.get("charge_plant", {})
	if C.is_empty() or not RenderAnim.plant_poses:
		return
	var carried: bool = source == "carried"
	var t0: float = T if carried else T + float(C.get("delay_ticks", 4)) * DT
	_cp = {"kind": text, "t0": t0, "end": -1.0, "ks": "", "el": 0.0, "carried": carried, "side": carried and _held_side, "full": false, "drop": "none", "cut": false}
	if carried:
		_cp["q0"] = q.duplicate()   # the brawl's last drawn pose: the charge eases from it
		_cp["h0"] = hips
		_cp["c0"] = curl
	if not carried and not _ack.is_empty() and bool(_ack.get("lunge", false)):
		_ack.end = -1.0
		_ack.hold = maxf(float(_ack.hold), t0 - float(_ack.t0))
	debug["plants"] = int(debug.get("plants", 0)) + 1


## Cue `charge_drop`: "" a dodge or a guard dropped it, "reach" he let go and the rival was out of it.
func on_charge_drop(why: String) -> void:
	if not _cp.is_empty():
		_cp["drop"] = why


## Full as the sim counts it: B's flash is out (also one that came in the brawl before the carry), the stick at the top stage he can reach.
func _plant_full(f) -> bool:
	if String(_cp.kind) == "stick":
		return DirBeamMove.fullNow(f)
	return (DirBrawl._hvG(f, DirBrawl.GC_IPK) & 8) != 0


## The charge ended this tick: true when something took it, false when he let it go or a brawl took him in.
func _plant_cut(S: SimState, f) -> bool:
	var drop: String = String(_cp.drop)
	if drop != "none":
		return drop != "reach"
	if f.stunTicks > 0:
		return true
	if f.rush != null or DirBands.pending(f):
		return false   # let go: he's closing in
	var ex = S.dirS.ex
	return not (ex != null and (ex.A == f or ex.D == f) and DirBrawl.isBrawl(ex))


## B taken into a brawl and still held: the brawl's wound heavy, B still down. {} when not. He keeps the planted pose until the brawl lets the blow go, whatever the brawl would draw under it: handed in full it has nothing
## to draw (the brawl never saw his wind-up, and he stood idle holding a full charge); handed in before full it starts the punch and pulls back into its own hold.
func _plant_held_in(S: SimState, f) -> Dictionary:
	if String(_cp.kind) != "b" or String(_cp.drop) != "none" or f.stunTicks > 0:
		return {}
	var w: Dictionary = DirBrawl.winding(S, f)
	if w.is_empty() or f.input == null or not DirBrawl._down(f, DirBrawl.BIG) or int(w.get("n", 0)) >= int(DirBrawl.cfg().heavy.charge.maxTicks):
		return {}
	return w


## A planted charge in the air, and on its closing flight: arms and torso from the charge, legs and hips from what he is doing under it (the flight). The torso keeps the charge's lean, whatever the hips under it do.
func _plant_legs(under_q: Array[Quaternion], under_h: Vector3, k: float) -> void:
	if k <= 0.001:
		return
	var ix: Dictionary = AnimRig.index
	var pv: int = ix["pelvis"]
	var sp: int = ix["spine_1"]
	var torso: Quaternion = q[pv] * q[sp]
	q[pv] = q[pv].slerp(under_q[pv], k)
	q[sp] = q[pv].inverse() * torso
	for bn in ["thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r"]:
		var i: int = ix[bn]
		q[i] = q[i].slerp(under_q[i], k)
	hips = hips.lerp(under_h, k)


## How airborne he is, 0 to 1: the same height the hover breathes from.
func _plant_air(S: SimState, f) -> float:
	var off: float = float(AnimData.locomotion.get("hover", {}).get("off_ground", 8.0))
	return smoothstep(off * 0.5, off * 2.0, f.y - WorldWater.floorAt(S, f.x, f.z))


func _plant_layer(S: SimState, f) -> void:
	if _cp.is_empty():
		return
	var C: Dictionary = AnimData.agency.get("charge_plant", {})
	if C.is_empty() or not RenderAnim.plant_poses:
		_cp = {}
		return
	var T: float = S.T
	var on: bool = DirBrawl.inPlace(f) and f.rush == null and f.stunTicks <= 0 and (f.state == "free" or f.state == "charging" or f.state == "locked")   # locked: a charge holds on through his rival's exchange
	var carried: bool = bool(_cp.carried)
	var t: float = T - float(_cp.t0)
	if carried:
		t = maxf(t, 0.0)
	if t < 0.0:
		if not on:
			_cp = {}   # let go before the look came on: nothing ever showed
		return
	if float(_cp.end) < 0.0:
		var held_in: Dictionary = {} if on else _plant_held_in(S, f)
		if not held_in.is_empty():
			_cp.held_in = true
			_cp.el = float(held_in.get("n", 0))
			_cp.full = float(held_in.get("charge", 0.0)) >= 1.0
			_pin_n = int(S.dirS.ex.n)
			_pin_kind = "b"
			_pin_side = bool(_cp.side)
			_held_side = _pin_side
		elif bool(_cp.get("rushed", false)) and f.rush == null and bool(_cp.get("flight", false)):
			if _ci_w > 0.001 or _contact_now:
				_cp = {}   # arrived on the blow: nothing may cover it
				return
			_cp.cut = true   # arrived: the blow takes over (his state turns "locked" with it, and a locked charge would otherwise hold on)
			_cp.end = T - DT
		elif on:
			var block: Dictionary = C.get("b", {})
			if String(_cp.kind) == "stick":
				var dir: int = DirStick._g(f, DirStick.ST_PEND) & 7
				block = C.get("stick", {}).get(DirStick.NAMES[dir] if dir >= 1 and dir <= 4 else "toward", {})
			var id: String = _snap_id(block)
			if AnimData.keysets.has(id) or AnimData.entries.has(id):
				_cp.ks = id
			_cp.el = float(S.tick - (DirBrawl._hvG(f, DirBrawl.GC_IP) - 1))   # the charge's own clock, from the press
			_cp.full = _plant_full(f)
			_cp.drop = "none"   # an ending said while he still charges was another blow's
		elif String(_cp.drop) == "none" and f.stunTicks <= 0 and String(_cp.ks) != "" and not bool(_cp.get("held_in", false)) and (f.rush != null or (DirBands.pending(f) and not bool(_cp.get("rushed", false)))):
			_cp.flight = true   # let go and closing in: the loaded arm goes with him, until the flight ends (the blow that follows is not the charge's)
			_cp.full = false
			if f.rush != null:
				_cp.rushed = true
		elif bool(_cp.get("held_in", false)):
			if _ci_w > 0.001 or _contact_now:
				_cp = {}   # the blow is on him: nothing may cover it
				return
			_cp.cut = true   # let go: the blow takes over
			_cp.end = T - DT
		else:
			_cp.cut = _plant_cut(S, f)
			_cp.end = T - DT if bool(_cp.cut) else T   # a cut is half gone on the tick it's seen
			var hx = S.dirS.ex
			if not bool(_cp.cut) and hx != null and (hx.A == f or hx.D == f) and DirBrawl.isBrawl(hx):
				# a brawl takes it in: its charged blow stays on the side it was planted on (the brawl picks a side by chance, and the loaded arm swapped)
				_pin_n = int(hx.n)
				_pin_kind = String(_cp.kind)
				_pin_side = bool(_cp.side)
				_held_side = _pin_side
	if String(_cp.ks) == "":
		if float(_cp.end) >= 0.0:
			_cp = {}
		return
	var ramp: float = maxf(float(C.get("in_ticks", 6)), 6.0) * DT
	var w: float = 1.0 if carried else smoothstep(0.0, ramp, t)
	if float(_cp.end) >= 0.0:
		var out_t: float = maxf(float(C.get("cut_ticks", 2)), 1.0) if bool(_cp.cut) else maxf(float(C.get("out_ticks", 6)), 6.0)
		var x: float = (T - float(_cp.end)) / (out_t * DT)
		if x >= 1.0:
			_cp = {}
			return
		w *= 1.0 - smoothstep(0.0, 1.0, x)
	w *= float(C.get("weight", 0.95)) * (0.6 if RenderAnim.reduced_motion else 1.0)
	var shake: float = _signed(S.tick, slot) * float(C.get("tremble", 0.5)) if (bool(_cp.full) and float(_cp.end) < 0.0 and not RenderAnim.reduced_motion) else 0.0
	var under_q: Array[Quaternion] = q.duplicate()
	var under_h: Vector3 = hips
	if AnimData.entries.has(String(_cp.ks)):
		# a charge with its own two-step sequence (wave snap1): B's held coil, and the Protagonist's toward stick; from its set into its deep pose as the charge loads, the loaded arm kept as the set has it
		var k: float = smoothstep(float(C.get("load_from", 14)), float(C.get("load_to", 44)), float(_cp.el))
		_soft_mix(AnimData.entries[String(_cp.ks)].phases, [k], w, SN_LOADED_ARM, bool(_cp.side))
	else:
		var ks: Dictionary = AnimData.keysets[String(_cp.ks)]
		var base_q: Array[Quaternion] = q.duplicate()
		var base_h: Vector3 = hips
		var base_c: Vector2 = curl
		_set_pose(AnimData.pose(String(ks["keys"][0]["pose"]), bool(_cp.side)))
		var row: Dictionary = AnimData.press.get("styles", {}).get("heavy", {})
		if row.has("hold"):
			var was: float = hold_coil
			var was_side: bool = _held_side
			if carried:
				_held_side = bool(_cp.side)   # the shoulders wind back to the side the brawl had them
			_hold_coil(row.hold, float(_cp.el), 200.0, -1.0, T, float(ks.get("hold_w", 1.0)))   # a stick charge keeps the body of its direction
			_held_side = was_side
			hold_coil = was
		for i in range(AnimRig.N):
			q[i] = base_q[i].slerp(q[i], w)
		hips = base_h.lerp(hips, w)
		curl = base_c.lerp(curl, w)
	_plant_legs(under_q, under_h, 1.0 if bool(_cp.get("flight", false)) else _plant_air(S, f))
	hips.x += shake * w   # after the legs: in the air the flight's hips would take the tremble with them
	if carried and float(_cp.end) < 0.0:
		var s: float = smoothstep(0.0, ramp, t)
		if s < 1.0:
			var q0: Array = _cp.q0
			for i in range(AnimRig.N):
				q[i] = AnimJoints.slerp_limb(q0[i], q[i], s) if (AnimJoints.ik_limits and AnimJoints.is_limb[i] == 1) else (q0[i] as Quaternion).slerp(q[i], s)
			hips = (_cp.h0 as Vector3).lerp(hips, s)
			curl = (_cp.c0 as Vector2).lerp(curl, s)


# ------------------------------------------------------------------ a charged strike held in Pile-On (docs/animation/pile-charge.md; Game Design, rulings-2026-12-20.md section 5)
# Encounter's cue horde_charge ("start" with source B or stick, "release" with the level, "spoiled"; behind horde.json charge.enabled). The hold is the duel's charge (data/anim/agency.json charge_plant): B's held coil,
# the stick's charged chamber for its direction, loading over the Pile-On ladder and trembling once it is as full as it gets; let go at a level, the blow comes out of it. Read only. With the switch off nothing is said.

var _tap: Dictionary = {}           # a tapped B's early raise (agency.json charge_plant.early): ks, t0, tick0, rel (the release's tick, -1 while held), rel_t, blow (the strike that took it over, -1 none yet)
var _pc: Dictionary = {}            # the hold: stick, dir (DirStick's direction), t0 (when the look comes on), tick0, end (-1 while held), cut, w (the weight last drawn)
var _pc_ks: String = ""             # a charged release: the key set its blow is thrown with ("" the ordinary pick) ...
var _pc_tick: int = -100            # ... and the tick it was said
var _pc_heavy: String = ""          # the last charged B piece, so the next is another


func on_pile_charge(f, what: String, source: String, T: float, tick: int) -> void:
	var C: Dictionary = AnimData.agency.get("charge_plant", {})
	if C.is_empty():
		return
	match what:
		"start":
			var dir: int = 0
			if source == "stick":
				var rs: int = int(f.input.rsDir) if f.input != null else 0
				dir = DirStick.UP if rs == SimStrikeRead.UP else (DirStick.DOWN if rs == SimStrikeRead.DOWN else DirStick.TOWARD)   # in the crowd a flick to either side picks a body there and turns to it
			_pc = {"stick": source == "stick", "dir": dir, "t0": T + float(C.get("delay_ticks", 4)) * DT, "tick0": tick, "end": -1.0, "cut": false, "w": 0.0}
			debug["pile_holds"] = int(debug.get("pile_holds", 0)) + 1
		"release":
			_pc_ks = ""
			if not _tap.is_empty() and int(_tap.rel) < 0:
				if tick - int(_tap.tick0) <= int(_tap.tap):
					_tap.rel = tick
					_tap.rel_t = T
					_pc = {}   # a tap: the raise goes straight into its blow, and no coil shows
					return
				_tap = {}   # held past the tap: the charge's own piece from here
			if _pc.is_empty():
				return
			if int(source) >= 1:
				_pc_ks = _stick_charged_ks(f, int(_pc.dir)) if bool(_pc.stick) else _pile_heavy_ks(f, tick)
				_pc_tick = tick
			if T < float(_pc.t0):
				_pc = {}   # a tap: nothing showed
			elif float(_pc.end) < 0.0:
				_pc.end = T
		"spoiled":
			_tap = {}
			if not _pc.is_empty():
				_pc.end = T
				_pc.cut = true


## The piece a tapped B would throw, said at the press (cue horde_b_piece; docs/animation/pending/b-raise/README.md): its raise starts at once instead of at the release.
func on_b_piece(piece: String, T: float, tick: int) -> void:
	var E: Dictionary = AnimData.agency.get("charge_plant", {}).get("early", {})
	if not bool(E.get("enabled", false)) or pair_key == "" or not AnimData.pair_ready(pair_key):
		return
	var id: String = AnimData.resolve_strike(pair_key, piece)
	if not AnimData.keysets.has(id):
		return
	_tap = {"ks": id, "t0": T, "tick0": tick, "rel": -1, "rel_t": -1.0, "blow": -1, "top": int(E.get("top_ticks", 9)), "tap": int(E.get("tap_ticks", 8)), "blend": maxi(int(E.get("blend_ticks", 6)), 1)}


## How far the early raise is up: 0 at the press, 1 from `top` ticks on.
func _tap_u(T: float) -> float:
	return smoothstep(0.0, float(_tap.top) * DT, T - float(_tap.t0))


## How far a button still held has gone over from the raise into the charge's coil: 0 inside the tap's limit.
func _tap_coil_in(S: SimState) -> float:
	var el: float = float((S.tick if int(_tap.rel) < 0 else int(_tap.rel)) - int(_tap.tick0))
	return smoothstep(float(_tap.tap), float(int(_tap.tap) + int(_tap.blend)), el)


## The raise itself, over whatever is under it, until the blow's own beat takes it over (the strike layer, _exchange_layers).
func _tap_raise_layer(S: SimState, f) -> void:
	if _tap.is_empty():
		return
	if not S.hordeOn or f.hd == null or f.out or f.hd.phase == 7 or (int(_tap.rel) >= 0 and S.tick - int(_tap.rel) > 60):
		_tap = {}
		return
	if int(_tap.blow) >= 0:
		return
	var k: float = _tap_u(S.T) * (1.0 - _tap_coil_in(S))
	if k <= 0.001:
		return
	var P: AnimPose = AnimData.pose(String(AnimData.keysets[String(_tap.ks)]["keys"][0]["pose"]), false)
	var under_q: Array[Quaternion] = q.duplicate()
	var under_h: Vector3 = hips
	AnimPose.mix(q, P.q, k)
	hips = hips.lerp(P.hips, k)
	curl = curl.lerp(P.curl, k)
	_plant_legs(under_q, under_h, maxf(_plant_air(S, f), smoothstep(40.0, 200.0, Vector2(f.vx, f.vy).length())))
	debug["tap_raise"] = k


## A charged B: one of Combat's held heavies (brawl.heavy.held), another than the last.
func _pile_heavy_ks(f, salt: int) -> String:
	var rows: Array = DirRecipe.rec().get("pools", {}).get(DirRecipe.poolKey(f), {}).get("brawl.heavy.held", [])
	var n: int = rows.size()
	if n == 0 or pair_key == "" or not AnimData.pair_ready(pair_key):
		return ""
	var start: int = _hash(salt, slot, 29) % n
	for step in range(n):
		var id: String = AnimData.resolve_strike(pair_key, String(rows[(start + step) % n].id))
		if id != _pc_heavy and AnimData.keysets.has(id):
			_pc_heavy = id
			return id
	return ""


func _pile_charge_layer(S: SimState, f) -> void:
	if _pc.is_empty():
		return
	var C: Dictionary = AnimData.agency.get("charge_plant", {})
	if C.is_empty() or not RenderAnim.pile_charge or not S.hordeOn or f.hd == null:
		_pc = {}
		return
	var T: float = S.T
	if float(_pc.end) < 0.0 and (f.out or f.hd.phase == 7 or DirHorde._tg(f, DirHorde.T_CH) == 0):
		_pc.end = T   # an ending no cue said
		_pc.cut = true
	var t: float = T - float(_pc.t0)
	if t < 0.0:
		return
	var w: float = smoothstep(0.0, maxf(float(C.get("in_ticks", 6)), 6.0) * DT, t)
	if float(_pc.end) >= 0.0:
		var out_t: float = maxf(float(C.get("cut_ticks", 2)), 1.0) if bool(_pc.cut) else maxf(float(C.get("out_ticks", 6)), 6.0)
		var x: float = (T - float(_pc.end)) / (out_t * DT)
		# let go: it gives way to the blow, and is gone before the blow lands (nothing covers the contact)
		var left: float = 1.0 if bool(_pc.cut) or f.hd.at == 0 else clampf(float(int(f.hd.at) - S.tick - 1) / 4.0, 0.0, 1.0)
		if x >= 1.0 or left <= 0.0 or (not bool(_pc.cut) and _contact_now):
			_pc = {}
			return
		w = float(_pc.w) * (1.0 - smoothstep(0.0, 1.0, x)) * left
	else:
		_pc.w = w
	var drawn: float = w * float(C.get("weight", 0.95)) * (0.6 if RenderAnim.reduced_motion else 1.0)
	if not _tap.is_empty():
		drawn *= _tap_coil_in(S)
	if drawn <= 0.001:
		return
	var pair: String = pair_key
	var block: Dictionary = C.get("stick", {}).get(DirStick.NAMES[int(_pc.dir)], {}) if bool(_pc.stick) else C.get("b", {})
	var id: String = String(block.get(pair, ""))
	var el: float = float(S.tick - int(_pc.tick0))
	var under_q: Array[Quaternion] = q.duplicate()
	var under_h: Vector3 = hips
	var full: bool = float(_pc.end) < 0.0 and DirBeamMove.fullNow(f)
	# the Pile-On ladder is the strike's own (stick.json's stages), shorter than the planted charge's: the body is loaded by its second stage
	var k: float = smoothstep(float(C.get("delay_ticks", 4)), float(DirBeamMove.strikeCfg().stageTicks[1]), el)
	if AnimData.entries.has(id):
		_soft_mix(AnimData.entries[id].phases, [k], drawn, SN_LOADED_ARM, false)
	elif AnimData.keysets.has(id):
		var ks: Dictionary = AnimData.keysets[id]
		var base_q: Array[Quaternion] = q.duplicate()
		var base_h: Vector3 = hips
		var base_c: Vector2 = curl
		_set_pose(AnimData.pose(String(ks["keys"][0]["pose"]), false))
		var row: Dictionary = AnimData.press.get("styles", {}).get("heavy", {})
		if row.has("hold"):
			var was: float = hold_coil
			var was_side: bool = _held_side
			_held_side = false
			_hold_coil(row.hold, k * float(C.get("load_to", 44)), 200.0, -1.0, T, float(ks.get("hold_w", 1.0)))
			_held_side = was_side
			hold_coil = was
		for i in range(AnimRig.N):
			q[i] = base_q[i].slerp(q[i], drawn)
		hips = base_h.lerp(hips, drawn)
		curl = base_c.lerp(curl, drawn)
	else:
		return
	# a seat that moves or floats keeps the charge's arms and torso, and takes its legs from what is under it
	_plant_legs(under_q, under_h, maxf(_plant_air(S, f), smoothstep(40.0, 200.0, Vector2(f.vx, f.vy).length())))
	if full and not RenderAnim.reduced_motion:
		hips.x += _signed(S.tick, slot) * float(C.get("tremble", 0.5)) * w
	debug["pile_charge_w"] = drawn


## Flight locomotion (docs/animation/flight-locomotion.md; data/anim/locomotion.json). A free fighter moves with weight: an acceleration lean on a spring that overshoots (the shoulders lead, the pelvis, neck and head follow), a braking
## flare when he stops hard from speed, a dash's anticipation (a short coil with the weight back, which the surge then carries forward), a bank into a curve and a hover that breathes. Everything is read from the sim's velocity, the dash
## input and the height above the ground; nothing is written. Every ramp is 6 ticks or more (the snappy profile solves on twos: a shorter ramp reads as a snap). It stands aside while the fighter is in an exchange, a lock, a rush, a hold,
## a recoil or a launch (they draw the body themselves) and eases away over `enter_ticks` rather than cutting.
func _loco_layer(S: SimState, f, dt: float) -> void:
	var L: Dictionary = AnimData.locomotion
	if L.is_empty() or not RenderAnim.flight_loco:
		_lo_act = 0.0
		return
	var T: float = S.T
	var ex = S.dirS.ex
	var busy: bool = f.state != "free" or f.rush != null or (ex != null and (ex.A == f or ex.D == f)) or f.beamCharge != null or not _gr.is_empty() or not _rc.is_empty() or not _ack.is_empty()
	var adv: bool = dt > 0.0005   # a frame with no sim time passing draws the state as it is and moves nothing (a 144 Hz view solves several times a tick)
	var dts: float = maxf(dt, 0.0005)
	_lo_act = move_toward(_lo_act, 0.0 if busy else 1.0, dt * 60.0 / maxf(float(L.get("enter_ticks", 8)), 6.0))
	var vf: float = f.vx * vface
	var vy: float = f.vy
	var speed: float = Vector2(vf, vy).length()
	var first: bool = not _lo_have
	var af: float = 0.0 if first else (vf - _lo_vf) / dts
	var heading: float = atan2(vy, vf) if speed > 60.0 else _lo_hd
	var om: float = 0.0
	if not first and speed > 60.0:
		om = wrapf(heading - _lo_hd, -PI, PI) / dts
	if adv:
		_lo_vf = vf
		_lo_hd = heading
		_lo_have = true
	var Ln: Dictionary = L.lean
	var lk: float = 1.0 - exp(-dts / maxf(float(Ln.get("filter_s", 0.05)), 0.005))
	if adv:
		_lo_af += (af - _lo_af) * lk
		_lo_om += (om - _lo_om) * lk
	# the dash: the press starts a short coil with the weight back, which the surge's own forward lean then takes over
	var dash_on: bool = bool(f.input.dash) if f.input != null else false
	if dash_on and not _lo_dash:
		_lo_dash_t0 = T
	_lo_dash = dash_on
	var D: Dictionary = L.dash
	var dt_n: float = (T - _lo_dash_t0) / (maxf(float(D.get("dash_ticks", 8)), 6.0) * DT)
	var pre: float = smoothstep(0.0, 0.75, dt_n) * (1.0 - smoothstep(0.75, 1.6, dt_n)) if (_lo_dash_t0 > -5.0 and dt_n < 1.7) else 0.0
	# the lean spring: forward acceleration pitches the torso forward, braking back; underdamped, so the lean overshoots as the speed settles
	var tgt: float = clampf(_lo_af / float(Ln.get("acc_ref", 2600.0)), -1.0, 1.0) - float(D.get("lean_back", 0.5)) * pre
	var FPx: Dictionary = L.get("fighters", {}).get(_fid, {})   # his own: the Protagonist floaty (a softer damping, more overshoot), the Anti-hero crisp
	var stiff: float = float(Ln.get("stiff", 110.0))
	var damp: float = float(Ln.get("damp", 9.0)) * float(FPx.get("damp", 1.0))
	if adv:
		_lo_lv += (-stiff * (_lo_lean - tgt) - damp * _lo_lv) * dts
		_lo_lean += _lo_lv * dts
	var calm: float = 0.5 if RenderAnim.reduced_motion else 1.0
	var ix: Dictionary = AnimRig.index
	var a: float = _lo_act
	var lv: float = clampf(_lo_lean, -1.5, 1.5)
	if lv < 0.0:
		lv *= float(Ln.get("back_scale", 0.75))   # braking leans back less than accelerating leans forward
	var lean_rad: float = deg_to_rad(float(Ln.get("max_deg", 11.0))) * lv * a * calm * float(FPx.get("lean", 1.0))
	# forward is a negative turn about z in the model (the hair streams back on a positive one): the shoulders lead
	var lag: Dictionary = Ln.get("lag", {})
	q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 0, 1), -lean_rad * 0.4)
	q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), -lean_rad * 0.55)
	q[ix["pelvis"]] = q[ix["pelvis"]] * Quaternion(Vector3(0, 0, 1), -lean_rad * float(lag.get("pelvis", -0.22)))
	q[ix["neck"]] = q[ix["neck"]] * Quaternion(Vector3(0, 0, 1), lean_rad * float(lag.get("neck", 0.25)))
	q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), lean_rad * float(lag.get("head", 0.3)))
	hips.y -= float(D.get("dip", 2.4)) * pre * a * calm
	# the braking flare: stopping hard from speed throws the legs forward and the arms out (the brake skid's own pose, a part weight)
	var Fl: Dictionary = L.flare
	var flare_t: float = 0.0
	if vf > float(Fl.get("min_speed", 330.0)) and _lo_af < -float(Fl.get("brake_ref", 1800.0)):
		flare_t = smoothstep(float(Fl.get("brake_ref", 1800.0)), 2.0 * float(Fl.get("brake_ref", 1800.0)), -_lo_af)
	_lo_flare = move_toward(_lo_flare, flare_t, dt * 60.0 / maxf(float(Fl.get("ticks", 8)), 6.0))
	if _lo_flare > 0.002 and AnimData.pose_exists(String(Fl.get("pose", ""))):
		_mix_pose(AnimData.pose(String(Fl.pose)), float(Fl.get("w", 0.45)) * _lo_flare * a * calm)
	# the bank: the velocity's heading turning rolls the body about its forward axis and leans it into the turn
	var B: Dictionary = L.bank
	var bank_t: float = clampf(_lo_om / float(B.get("omega_ref", 3.2)), -1.0, 1.0) * smoothstep(float(B.get("min_speed", 280.0)) * 0.6, float(B.get("min_speed", 280.0)) * 1.6, speed)
	_lo_bank = move_toward(_lo_bank, bank_t, dt * 60.0 / 8.0)
	var roll: float = deg_to_rad(float(B.get("roll_deg", 12.0))) * _lo_bank * a * calm
	if absf(roll) > 0.0005:
		q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(1, 0, 0), roll * 0.5)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(1, 0, 0), roll * 0.6)
		q[ix["pelvis"]] = q[ix["pelvis"]] * Quaternion(Vector3(1, 0, 0), -roll * 0.35)
		q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(1, 0, 0), -roll * 0.5)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), -absf(roll) * float(B.get("lean_in", 0.35)))
	# the hover breathes: the chest and the shoulders rise and settle, the head eases against them, the hips float, at his own rate and depth
	var H: Dictionary = L.hover
	var g: float = WorldWater.floorAt(S, f.x, f.z)
	var airborne: float = smoothstep(float(H.get("off_ground", 8.0)) * 0.5, float(H.get("off_ground", 8.0)) * 2.0, f.y - g)
	var still: float = 1.0 - smoothstep(float(H.get("still_speed", 140.0)) * 0.5, float(H.get("still_speed", 140.0)), speed)
	var hv: float = still * airborne * a
	if hv > 0.002:
		var FP: Dictionary = L.get("fighters", {}).get(_fid, {})
		var rate: float = float(H.get("rate_hz", 0.3)) * float(FP.get("rate", 1.0))
		var depth: float = float(FP.get("depth", 1.0)) * hv * calm
		var br: float = sin(T * TAU * rate + float(slot) * 1.7)
		var br2: float = sin(T * TAU * rate * 0.5 + float(slot) * 0.9)
		var ch: float = deg_to_rad(float(H.get("chest_deg", 1.6))) * depth
		q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 0, 1), -ch * 0.6 * br)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), -ch * br)
		q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), ch * 0.7 * br)
		var sh: float = deg_to_rad(float(H.get("shoulder_deg", 2.4))) * depth
		q[ix["clavicle_r"]] = q[ix["clavicle_r"]] * Quaternion(Vector3(0, 0, 1), sh * br)
		q[ix["clavicle_l"]] = q[ix["clavicle_l"]] * Quaternion(Vector3(0, 0, 1), sh * br)
		hips.y += float(H.get("bob", 0.9)) * depth * (br2 * 0.6 + br * 0.4)
	if RenderAnim.debug_checks:
		debug["loco_lean"] = _lo_lean
		debug["loco_flare"] = _lo_flare
		debug["loco_bank"] = _lo_bank
		debug["loco_hover"] = hv


## The surface under a free fighter, as a row of data/anim/ground_motion.json `surfaces`: World's gen 2 look class when WorldContact.lookAt exists (ice, snow, frost, mud, turf, litter, ash, crust, shingle, mapped by `look`), else the
## surface class World already has (WorldContact.surfaceAt: soil, sand, rock, paving, rubble, water).
func _ground_surface(S: SimState, f, G: Dictionary) -> String:
	if _gl_surface_override != "":
		return _gl_surface_override   # a test's, or a study's, own surface
	var look := Callable(WorldContact, "lookAt")
	if look.is_valid():
		var lc: String = String(look.call(S, f.x))
		if G.get("look", {}).has(lc):
			return String(G.look[lc])
		if G.get("surfaces", {}).has(lc):
			return lc
	var sk: String = String(WorldContact.surfaceAt(S, f.x))
	return sk if G.get("surfaces", {}).has(sk) else "soil"


## The pop (docs/animation/pop-juggle.md; data/anim/pop.json). Encounter's cue `pop` (text up, slam, tech, burst, land; the actor the popped fighter, `n` the landing tick, `dur` the ticks up, `amount` the height in body heights).
## The sim's arc carries him; here the body shows the phases of it. `_pop` is the phase now; `_pop_pw` the pose weights, each moved toward its target over `ramp_ticks` (6 or more), so every handover (a phase, a second cue, the end) is smooth.
func on_pop(text: String, n: int, dur: float, amount: float, T: float) -> void:
	var P: Dictionary = AnimData.pop
	if P.is_empty() or not RenderAnim.pop_juggle:
		return
	if text == "tech":
		on_tech(T)   # the air tech's own sequence (rt.air_tech): thrown open, then tucked
		_pop = {}
		return
	_pop = {"kind": text, "t0": T, "dur": maxf(dur, 6.0) * DT, "amt": clampf(amount / maxf(float(P.get("height_ref", 3.0)), 0.1), 0.0, 1.0), "set": n == 1, "spike": text == "land" and amount >= 0.5}
	debug["pops"] = int(debug.get("pops", 0)) + 1


func _pop_layer(S: SimState, f, dt: float) -> void:
	var P: Dictionary = AnimData.pop
	if P.is_empty() or not RenderAnim.pop_juggle:
		_pop = {}
		_pop_pw.clear()
		_pop_cap.clear()
		return
	var want: Dictionary = {}
	if not _pop.is_empty():
		var T: float = S.T
		var kind: String = String(_pop.kind)
		var age: float = T - float(_pop.t0)
		var big: float = 0.6 + 0.4 * float(_pop.amt)
		if kind == "up":
			var u: float = age / float(_pop.dur)
			var U: Dictionary = P.up
			var rs: Dictionary = U.rise
			var ap: Dictionary = U.apex
			var fl: Dictionary = U.fall
			var rise: float = 1.0 - smoothstep(float(rs.to[0]), float(rs.to[1]), u)
			var apex: float = smoothstep(float(ap["in"][0]), float(ap["in"][1]), u) * (1.0 - smoothstep(float(ap.out[0]), float(ap.out[1]), u))
			var fall: float = smoothstep(float(fl.from[0]), float(fl.from[1]), u)
			want[String(rs.pose)] = float(rs.w) * rise * big
			want[String(ap.pose)] = float(ap.w) * apex * big
			want[String(fl.pose)] = float(fl.w) * fall * big
			if u > 1.4:
				_pop = {}
		elif kind == "slam" or kind == "burst" or kind == "spike":
			var K: Dictionary = P.get(kind, {})
			if age < float(K.get("ticks", 8)) * DT:
				want[String(K.pose)] = float(K.w)
			else:
				_pop = {}
		elif kind == "land":
			var K2: Dictionary = P.land.spike if bool(_pop.spike) else (P.land.set if bool(_pop.set) else P.land.reel)
			if age < float(K2.ticks) * DT:
				want[String(K2.pose)] = float(K2.w)
			else:
				_pop = {}
		else:
			_pop = {}
	var bz: float = float(P.get("busy_scale", 0.35)) if not _seq.is_empty() else 1.0   # a beat plays on him (he strikes or guards from the apex): the pop gives way to it
	for wk in want.keys():
		want[wk] = float(want[wk]) * bz
	if f.state == "launched" or f.state == "dropped" or f.state == "down" or f.state == "locked":
		want.clear()   # a launch, a knockdown or a lock has the body
	var step: float = dt * 60.0 / maxf(float(P.get("ramp_ticks", 6)), 6.0)
	var calm: float = 0.6 if RenderAnim.reduced_motion else 1.0
	for pid in want:
		if not _pop_pw.has(pid):
			_pop_pw[pid] = 0.0
		_pop_cap[pid] = maxf(float(_pop_cap.get(pid, 0.0)), float(want[pid]))
	for pid in _pop_pw.keys():
		_pop_pw[pid] = move_toward(float(_pop_pw[pid]), float(want.get(pid, 0.0)), step * maxf(float(_pop_cap.get(pid, 0.5)), 0.2))
		if float(_pop_pw[pid]) <= 0.001 and not want.has(pid):
			_pop_pw.erase(pid)
			_pop_cap.erase(pid)
			continue
		if AnimData.pose_exists(String(pid)):
			_mix_pose(AnimData.pose(String(pid)), float(_pop_pw[pid]) * calm)
	debug["pop_w"] = _pop_pw.size()


## True while the air recovery runs, or on the tick it starts (the lead layer asks before the recovery layer has set its clock): control back in the air, well off the ground, at speed (the recovery's own conditions).
func _recovering(S: SimState, f) -> bool:
	var Rc: Dictionary = AnimData.locomotion.get("recover", {})
	if Rc.is_empty() or not RenderAnim.air_recover:
		return false
	if _ar_t0 > -5.0:
		return true
	if f.state == "free" and (_ar_prev == "launched" or _ar_prev == "dropped") and f.rush == null:
		var g: float = WorldWater.floorAt(S, f.x, f.z)
		return f.y - g > float(Rc.get("min_air", 40.0)) and maxf(Vector2(f.vx, f.vy).length(), _ar_speed) > float(Rc.get("min_speed", 250.0))
	return false


## The air recovery (docs/animation/air-recovery.md; data/anim/locomotion.json `recover`). When control comes back in the air (he was launched or dropped and is free again, well off the ground), the body catches itself: the arms fling wide and
## the legs come under (the brake skid's entry pose, a part weight), and the torso rocks once past upright and settles, by how fast he was going. Read from the sim's state and speed; nothing is written. Ramps are 6 ticks or more (the snappy
## profile solves on twos); it stands aside while he is busy and ends over `ticks`.
func _air_recover_layer(S: SimState, f, dt: float) -> void:
	var L: Dictionary = AnimData.locomotion
	var Rc: Dictionary = L.get("recover", {})
	var st: String = String(f.state)
	var T: float = S.T
	if not Rc.is_empty() and RenderAnim.air_recover and st == "free" and (_ar_prev == "launched" or _ar_prev == "dropped") and f.rush == null:
		var g: float = WorldWater.floorAt(S, f.x, f.z)
		var spd: float = Vector2(f.vx, f.vy).length()
		spd = maxf(spd, _ar_speed)
		if f.y - g > float(Rc.get("min_air", 40.0)) and spd > float(Rc.get("min_speed", 250.0)):
			_ar_t0 = T
			_ar_p = clampf(spd / float(Rc.get("ref_speed", 1500.0)), float(Rc.get("p_min", 0.3)), 1.0)
			_ar_side = 1.0 if f.spin >= 0.0 else -1.0
	if st == "launched" or st == "dropped":
		_ar_speed = maxf(_ar_speed * pow(0.95, dt * 60.0), Vector2(f.vx, f.vy).length())
	else:
		_ar_speed = _ar_speed * pow(0.95, dt * 60.0)
	_ar_prev = st
	if _ar_t0 < -5.0 or Rc.is_empty():
		return
	var u: float = (T - _ar_t0) / (maxf(float(Rc.get("ticks", 24)), 24.0) * DT)
	if u >= 1.0:
		_ar_t0 = -10.0
		return
	var exr = S.dirS.ex
	var busy: bool = st != "free" or f.rush != null or not _rc.is_empty() or not _ack.is_empty() or (exr != null and (exr.A == f or exr.D == f)) or f.beamCharge != null or not _gr.is_empty()
	if busy:
		_ar_t0 = -10.0
		return
	var env: float = smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.25, 1.0, u))
	var calm: float = 0.6 if RenderAnim.reduced_motion else 1.0
	var pid: String = String(Rc.get("pose", ""))
	var rfo: Dictionary = Rc.get("fighters", {}).get(_fid, {})
	if rfo.has("poses"):
		# the three beats (docs/animation/air-brake-looks-plan.md): the tuck (the knees up, the hands in), then the sweep (the arms out and down, the legs dropped under him), and the sweep lets go into the guard
		var rp: Dictionary = rfo.poses
		var wt: float = smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.26, 0.42, u))
		var wo: float = smoothstep(0.26, 0.42, u) * (1.0 - smoothstep(0.55, 1.0, u))
		if AnimData.pose_exists(String(rp.get("tuck", ""))):
			_mix_pose(AnimData.pose(String(rp.tuck)), float(Rc.get("tuck_w", 0.8)) * wt * _ar_p * calm)
		if AnimData.pose_exists(String(rp.get("open", ""))):
			_mix_pose(AnimData.pose(String(rp.open)), float(Rc.get("open_w", 0.7)) * wo * _ar_p * calm)
	elif AnimData.pose_exists(pid):
		_mix_pose(AnimData.pose(pid), float(Rc.get("w", 0.5)) * env * _ar_p * calm)
	# the torso rocks once past upright and settles
	var rock: float = float(Rc.get("rock", 0.2)) * sin(u * TAU) * (1.0 - u) * _ar_p * calm
	var ix: Dictionary = AnimRig.index
	q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 0, 1), -rock * 0.5)
	q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), -rock * 0.7)
	q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), rock * 0.5)
	q[ix["pelvis"]] = q[ix["pelvis"]] * Quaternion(Vector3(1, 0, 0), rock * 0.35 * _ar_side)
	if RenderAnim.debug_checks:
		debug["ar_env"] = env
		debug["ar_u"] = u


## Ground locomotion (docs/animation/ground-locomotion.md; data/anim/ground_motion.json). A free fighter on the ground walks and runs on a gait (thighs swinging in turn, the swing knee lifting, the hips bobbing, the shoulders against the
## pelvis; a cycle every `stride` units covered, so it follows his speed and his direction), kicks off the ground when he rises from it and absorbs his landing by how fast he arrived and what he arrived on (sand slides and sinks, rock is
## crisp, rubble stumbles, water wades). Read from the sim's velocity and ground; nothing is written. Every ramp is 6 ticks or more (the snappy profile solves on twos). It stands aside while he is in an exchange, a lock, a rush, a hold,
## a recoil, a press-ack or a launch, and eases away over `enter_ticks`.
func _ground_layer(S: SimState, f, dt: float) -> void:
	var G: Dictionary = AnimData.ground_motion
	if G.is_empty() or not RenderAnim.ground_loco:
		_gl_act = 0.0
		return
	var T: float = S.T
	var ex = S.dirS.ex
	var busy: bool = f.state != "free" or f.rush != null or (ex != null and (ex.A == f or ex.D == f)) or f.beamCharge != null or not _gr.is_empty() or not _rc.is_empty() or not _ack.is_empty()
	_gl_act = move_toward(_gl_act, 0.0 if busy else 1.0, dt * 60.0 / maxf(float(G.get("enter_ticks", 8)), 6.0))
	var g: float = WorldWater.floorAt(S, f.x, f.z)
	var grounded: bool = f.y - g < 6.0 and f.state == "free"
	var vy: float = f.vy
	var vf: float = f.vx * vface
	var sp: float = absf(vf)
	var surf_key: String = _ground_surface(S, f, G)
	var SR: Dictionary = G.get("surfaces", {}).get(surf_key, {})
	if _gl_have and not busy:
		var TO: Dictionary = G.takeoff
		var LD: Dictionary = G.land
		if _gl_grounded and not grounded and vy > float(TO.get("min_vy", 150.0)):
			_gl_to_t0 = T
			_gl_to_p = clampf(vy / 1000.0, 0.25, 1.0)
		elif (not _gl_grounded) and grounded and _gl_prev_vy < -float(LD.get("min_vy", 140.0)):
			_gl_ld_t0 = T
			_gl_ld_p = clampf(-_gl_prev_vy / float(LD.get("ref_vy", 1400.0)), 0.12, 1.0)
			_gl_ld_row = surf_key
			_gl_ld_dir = signf(vf) if absf(vf) > 40.0 else 0.0
			_gl_ld_ticks = -1.0
		elif _gl_grounded and grounded and bool(G.get("step_up", {}).get("enabled", false)):
			# the step-up (Game Design, docs/design/buildings.md 2026-11-20; World's floor-rise): the floor lifted him by more than `min_bh` body heights since the last solve while he stayed on it (a bank under a rising lake floor), so the
			# sim moved him up in one tick. The view plays the landing crouch's opening frames, `ticks` of them; the body is never moved down into the bank (nothing is ever drawn inside it). A hop, a fall or a jump of place is not a lift.
			var SU: Dictionary = G.step_up
			var lift: float = f.y - _gl_prev_y
			if lift > float(SU.get("min_bh", 0.5)) * float(SU.get("bh", 75.0)) and absf(SimWrap.sdx(_gl_prev_x, f.x)) <= float(SU.get("max_move", 200.0)) and vy < float(TO.get("min_vy", 150.0)):
				_gl_ld_t0 = T
				_gl_ld_p = clampf(lift / maxf(float(SU.get("bh", 75.0)) * float(SU.get("ref_bh", 2.0)), 1.0), float(SU.get("p_min", 0.5)), 1.0)
				_gl_ld_row = surf_key
				_gl_ld_dir = 0.0
				_gl_ld_ticks = float(SU.get("ticks", 12))
				debug["step_ups"] = int(debug.get("step_ups", 0)) + 1
	_gl_grounded = grounded
	_gl_prev_vy = vy
	_gl_prev_y = f.y
	_gl_prev_x = f.x
	_gl_have = true
	var calm: float = 0.5 if RenderAnim.reduced_motion else 1.0
	var a: float = _gl_act * calm
	var ix: Dictionary = AnimRig.index
	var FP: Dictionary = G.get("fighters", {}).get(_fid, {})
	var Gt: Dictionary = G.gait
	# the gait: a phase of the distance covered (signed: backing up runs the cycle the other way)
	var cad: float = float(FP.get("cadence", 1.0))
	# the cycle's rate is capped at 6.5 a second (the bob is twice that, under the 15 Hz the twos solve can show)
	_gl_ph = fposmod(_gl_ph + clampf(vf / maxf(float(Gt.get("stride", 64.0)), 10.0) * cad, -6.5, 6.5) * dt, 1.0)
	var gw: float = smoothstep(float(Gt.get("min_speed", 40.0)), float(Gt.get("full_speed", 130.0)), sp) * (1.0 - smoothstep(float(Gt.get("run_speed", 520.0)), float(Gt.get("max_speed", 900.0)), sp))
	gw *= 1.0 if grounded else 0.0
	_gl_gw = move_toward(_gl_gw, gw, dt * 60.0 / 8.0)
	if _gl_gw > 0.002:
		var u: float = clampf((sp - float(Gt.get("full_speed", 130.0))) / maxf(float(Gt.get("run_speed", 520.0)) - float(Gt.get("full_speed", 130.0)), 1.0), 0.0, 1.0)
		var th: Array = Gt.get("thigh", [0.12, 0.46])
		var kn: Array = Gt.get("knee", [0.4, 1.0])
		var bb: Array = Gt.get("bob", [0.5, 1.7])
		var tw: Array = Gt.get("twist", [0.02, 0.07])
		var amp: float = float(FP.get("amp", 1.0)) * float(SR.get("amp", 1.0)) * _gl_gw * a
		var A: float = lerpf(float(th[0]), float(th[1]), u) * amp
		var K: float = lerpf(float(kn[0]), float(kn[1]), u) * amp * float(SR.get("lift", 1.0))
		var s: float = sin(TAU * _gl_ph)
		var c: float = cos(TAU * _gl_ph)
		q[ix["thigh_r"]] = q[ix["thigh_r"]] * Quaternion(Vector3(0, 0, 1), A * s)
		q[ix["thigh_l"]] = q[ix["thigh_l"]] * Quaternion(Vector3(0, 0, 1), -A * s)
		q[ix["shin_r"]] = q[ix["shin_r"]] * Quaternion(Vector3(0, 0, 1), -K * maxf(0.0, c))
		q[ix["shin_l"]] = q[ix["shin_l"]] * Quaternion(Vector3(0, 0, 1), -K * maxf(0.0, -c))
		hips.y += lerpf(float(bb[0]), float(bb[1]), u) * float(FP.get("bob", 1.0)) * _gl_gw * a * (0.5 - 0.5 * cos(2.0 * TAU * _gl_ph))
		var twr: float = lerpf(float(tw[0]), float(tw[1]), u) * _gl_gw * a
		q[ix["pelvis"]] = q[ix["pelvis"]] * Quaternion(Vector3(0, 1, 0), twr * s)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 1, 0), -twr * s * 1.2)
		q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 0, 1), -deg_to_rad(float(Gt.get("lean_deg", 2.5))) * u * _gl_gw * a * signf(vf))
	# the kick-off: the legs trail behind and the body stretches as he rises from the ground
	var TO2: Dictionary = G.takeoff
	var tt: float = (T - _gl_to_t0) / (maxf(float(TO2.get("ticks", 12)), 6.0) * DT)
	if _gl_to_t0 > -5.0 and tt < 1.0:
		var tr: float = minf(6.0 / maxf(float(TO2.get("ticks", 12)), 6.0), 0.5)   # in and out over 6 ticks at the least
		var e: float = (smoothstep(0.0, tr, tt) * (1.0 - smoothstep(tr, 1.0, tt))) * _gl_to_p * a
		q[ix["thigh_r"]] = q[ix["thigh_r"]] * Quaternion(Vector3(0, 0, 1), -float(TO2.get("kick", 0.32)) * e)
		q[ix["thigh_l"]] = q[ix["thigh_l"]] * Quaternion(Vector3(0, 0, 1), -float(TO2.get("kick", 0.32)) * e * 0.7)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), float(TO2.get("stretch", 0.18)) * e)
		hips.y += float(TO2.get("lift", 1.6)) * e
	# the landing: the hips sink by how fast he arrived, the knees flex, he settles; by surface
	var LD2: Dictionary = G.land
	var LR: Dictionary = G.get("surfaces", {}).get(_gl_ld_row, {})
	var ldn: float = maxf(_gl_ld_ticks if _gl_ld_ticks > 0.0 else float(LD2.get("ticks", 18)) * float(LR.get("ticks", 1.0)), 6.0)
	var lt: float = (T - _gl_ld_t0) / (ldn * DT)
	if _gl_ld_t0 > -5.0 and lt < 1.0:
		var lr: float = minf(6.0 / ldn, 0.5)   # in over 6 ticks at the least
		var env: float = smoothstep(0.0, lr, lt) * (1.0 - smoothstep(lr, 1.0, lt))
		var sk2: Array = LD2.get("sink", [3.0, 9.5])
		var fl2: Array = LD2.get("flex", [0.2, 0.62])
		var pp: float = _gl_ld_p
		var e2: float = env * a
		hips.y -= lerpf(float(sk2[0]), float(sk2[1]), pp) * float(LR.get("sink", 1.0)) * e2
		var fx: float = lerpf(float(fl2[0]), float(fl2[1]), pp) * e2
		var st: float = float(LR.get("stumble", 0.0))
		q[ix["thigh_r"]] = q[ix["thigh_r"]] * Quaternion(Vector3(0, 0, 1), fx * (1.0 + 0.5 * st))
		q[ix["thigh_l"]] = q[ix["thigh_l"]] * Quaternion(Vector3(0, 0, 1), fx * (1.0 - 0.4 * st))
		q[ix["shin_r"]] = q[ix["shin_r"]] * Quaternion(Vector3(0, 0, 1), -fx * float(LD2.get("knee", 1.15)) * (1.0 + 0.5 * st))
		q[ix["shin_l"]] = q[ix["shin_l"]] * Quaternion(Vector3(0, 0, 1), -fx * float(LD2.get("knee", 1.15)) * (1.0 - 0.4 * st))
		q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 0, 1), -fx * 0.25)
		if st > 0.0:
			q[ix["pelvis"]] = q[ix["pelvis"]] * Quaternion(Vector3(1, 0, 0), 0.09 * st * e2 * pp)   # the hips hitch as a knee catches
			hips.y += sin(lt * TAU * 1.5) * 0.8 * st * e2 * pp
		root_off.x += float(LR.get("slide", 0.0)) * pp * _gl_ld_dir * (1.0 - smoothstep(0.0, 1.0, lt)) * a   # this layer runs after the root's offset is made: it adds to it
	if RenderAnim.debug_checks:
		debug["gl_gait"] = _gl_gw
		debug["gl_phase"] = _gl_ph
		debug["gl_surface"] = surf_key


## The right stick's strike before the request starts (docs/animation/stick-pre.md; data/anim/stick_pre.json): the host passes Controls' `hub.strike_pre(slot)` ({dir 1 up, 2 down, 3 left, 4 right, depth}) while the stick leans in and the
## request has not started. This eases the direction's quick piece's chamber in at a part weight, so the press shows 2 to 3 ticks sooner, and lets go as the blow's own wind-up takes over (the request starting, a blow taken, a state
## change) or when no request follows (`stale_ticks`). A wrong pre-read costs a frame of pose and nothing else: nothing is written to the sim.
func _pre_layer(S: SimState, f, dt: float) -> void:
	var A: Dictionary = AnimData.stick_pre
	if A.is_empty() or not RenderAnim.stick_pre:
		_pre = {}
		_pre_w = 0.0
		return
	var T: float = S.T
	var rd: Dictionary = RenderAnim.strike_pre.get(slot, {})
	# in a blow of his own: the layers' own record of it (his wind-up cue, the press style playing), not the director's exchange: a body of another fight has its own director
	var busy: bool = f.state != "free" or f.rush != null or f.beamCharge != null or not _ack.is_empty() or not press.is_empty()
	var id: String = ""
	if not rd.is_empty() and not busy:
		var d: int = int(rd.get("dir", 0))
		var face: float = signf(float(f.face)) if float(f.face) != 0.0 else 1.0
		var nm: String = ""
		if d == 1:
			nm = "up"
		elif d == 2:
			nm = "down"
		elif d == 3 or d == 4:
			nm = "toward" if (d == 4) == (face > 0.0) else "away"
		id = String(A.get("dirs", {}).get(_fid, {}).get(nm, ""))
		if not AnimData.pose_exists(id):
			id = ""
	if id != "" and (_pre.is_empty() or String(_pre.id) != id) and not _pre_block:
		_pre = {"id": id, "t0": T, "end": -1.0, "dep": 0.0}
	elif id == "" and not _pre.is_empty() and float(_pre.end) < 0.0:
		_pre.end = T
	elif not _pre.is_empty() and float(_pre.end) < 0.0 and float(windup_cue.get("T", -10.0)) >= float(_pre.t0):
		_pre.end = T   # the request started: his wind-up cue has come, the blow's own wind-up takes over
	if not _pre.is_empty() and float(_pre.end) < 0.0:
		_pre.dep = clampf(float(rd.get("depth", 0.0)), 0.0, 1.0)
		if T - float(_pre.t0) > float(A.get("stale_ticks", 10)) * DT:
			_pre.end = T
			_pre_block = true
	if rd.is_empty():
		_pre_block = false
	var w: float = float(A.get("w", 0.5))
	var tgt: float = 0.0
	var rate: float = w * 60.0 * dt / maxf(float(A.get("exit_ticks", 6)), 1.0)
	if not _pre.is_empty() and float(_pre.end) < 0.0:
		tgt = w * lerpf(0.6, 1.0, float(_pre.dep))
		rate = w * 60.0 * dt / maxf(float(A.get("enter_ticks", 6)), 1.0)
	_pre_w = move_toward(_pre_w, tgt, rate)
	if _pre_w <= 0.0005 and tgt == 0.0:
		_pre_w = 0.0
		if not _pre.is_empty() and float(_pre.end) >= 0.0:
			_pre = {}
		return
	if not _pre.is_empty():
		debug["pre"] = int(debug.get("pre", 0)) + 1
		_mix_pose(AnimData.pose(String(_pre.id)), _pre_w * (0.6 if RenderAnim.reduced_motion else 1.0))


func _ack_layer(S: SimState, f, dt: float) -> void:
	if _ack.is_empty():
		return
	var A: Dictionary = AnimData.press_ack
	var T: float = S.T
	if A.is_empty() or not RenderAnim.press_ack:
		_ack = {}
		return
	if float(_ack.end) < 0.0:
		# the exchange starts: the sim's wind-up cue, a blow taken, his state or an approach leaving the idle stand; or the wait runs out
		var why: String = ""
		if float(windup_cue.get("T", -10.0)) > float(_ack.wind):
			why = "windup"
		elif _hit_n != int(_ack.hits):
			why = "hit"
		elif String(f.state) != "free":
			why = "state " + String(f.state)
		elif f.rush != null:
			why = "rush"
		elif T - float(_ack.t0) >= float(_ack.hold) and not (bool(_ack.get("lunge", false)) and DirInterrupt.grabChargeOn() and DirBands.pending(f)):   # grabCharge: the director holds him in the crouch past the cue's ticks (a stick short of its dwell): the body stays down
			why = "wait"
		if why != "":
			_ack.end = T
			debug["ack_end"] = why
	var w: float = smoothstep(0.0, maxf(float(_ack.get("enter", float(A.get("enter_ticks", 3)) * DT)), 0.001), T - float(_ack.t0))
	if float(_ack.end) >= 0.0:
		var x: float = (T - float(_ack.end)) / maxf(float(A.get("exit_ticks", 3)) * DT, 0.001)
		if x >= 1.0:
			_ack = {}
			return
		w *= 1.0 - smoothstep(0.0, 1.0, x)
	if RenderAnim.reduced_motion:
		w *= 0.6
	_mix_pose(AnimData.pose(String(_ack.pose)), w * float(_ack.w))


## The beam struggle's dig-in (docs/animation/struggle-dig-in.md; data/anim/struggle.json). Encounter's struggle writes the meeting point `S.game.clash.mid` (0 at A's hands, 1 at D's). The fighter it is pushing back
## digs in: the squash pose's legs, pelvis and spine mixed in by how far past the middle the point is on his side, a tremble from the strain, and the drawn body dragged back along the ground (the feet carving it).
## The winner leans in a little. Position is the sim's: only the drawn root moves. Weights ramp over `enter_ticks` (6 or more: the snappy profile solves on twos, so a shorter ramp reads as a snap).
func _struggle_layer(S: SimState, f, dt: float) -> void:
	var C: Dictionary = AnimData.struggle
	var c = S.game.clash
	var losing: float = 0.0
	var winning: float = 0.0
	if not C.is_empty() and RenderAnim.struggle_dig and c != null and float(c.mid) >= 0.0 and (c.A == f or c.D == f):
		var m: float = float(c.mid) if c.A == f else 1.0 - float(c.mid)   # 0.5 even; under it the point is nearer his hands and he is the one being pushed back
		losing = clampf((0.5 - m) * 2.0, 0.0, 1.0)
		winning = clampf((m - 0.5) * 2.0, 0.0, 1.0)
	var step: float = dt * 60.0 / maxf(float(C.get("enter_ticks", 10)), 6.0)
	_str_w = move_toward(_str_w, losing, step)
	_str_lead = move_toward(_str_lead, winning, step)
	var rate: float = float(C.get("slide_rate", 14.0)) if losing * float(C.get("slide_max", 9.0)) > _str_slide else float(C.get("return_rate", 10.0))
	_str_slide = move_toward(_str_slide, losing * float(C.get("slide_max", 9.0)), dt * rate)
	if _str_w <= 0.001 and _str_lead <= 0.001 and _str_slide <= 0.01:
		_str_w = 0.0
		_str_lead = 0.0
		_str_slide = 0.0
		return
	var calm: float = 0.4 if RenderAnim.reduced_motion else 1.0
	if _str_w > 0.001:
		var sp: Dictionary = AnimData.press.get("squash_pose", {})
		var pid: String = String(sp.get("by_fighter", {}).get(pair_key, sp.get("default", "brace")))
		if AnimData.pose_exists(pid):
			var spp: AnimPose = AnimData.pose(pid)
			var w: float = float(C.get("dig_w", 0.85)) * _str_w
			for bn in sp.get("bones", []):
				var bi: int = AnimRig.index[String(bn)]
				_press_slerp(bi, spp.q[bi], w)
			hips.y = minf(hips.y, lerpf(hips.y, spp.hips.y, w))
	# the feet carve: dragged back by the strain, trembling; the winner leans in
	_pr_dx += -_str_slide * calm + float(C.get("lead_dx", 2.5)) * _str_lead + _signed(S.tick, slot) * float(C.get("tremble", 0.6)) * _str_w * calm


## The clinch's grip layer (docs/animation/clinch-sizing.md slice C2; data/anim/clinch.json). The sim's hold arrives as a read, `on_hold(read, T)`: {partner (a fighter's slot), kind (tie, pummel, brace, pin, carry, strain, whiff,
## apart), role ("holder" or "held"), grade (-2 to 2), side ("l" or "r": the pummel's hand), grips ({"hand_r": "collar_r", ...}: each gripping hand to a region of the partner's body)}. The layer runs after the pose is made and
## before the flight lead: it mixes the pose of the kind in at a weight that ramps over `ramp_ticks`, then solves each gripping hand onto its region (IK, never bending past a limit: a hand that cannot reach ends short, and the
## shortfall is counted). The sim places the pair; this layer never moves a position.
func on_hold(read: Dictionary, T: float) -> void:
	var from: String = ""
	if not _gr.is_empty() and bool(_gr.get("on", false)) and _gr_w > 0.5 and String(_gr.get("kind", "")) != String(read.get("kind", "")):
		from = String(_gr.get("kind", ""))   # the kind changes while he is held: the old pose gives way over kind_ticks
	else:
		_gr_gs = float(read.get("grade", 0.0))
	_gr = read.duplicate(true)
	_gr["on"] = true
	_gr["t0"] = T
	if from != "":
		_gr["from"] = from
		_gr["k_t0"] = T


func on_hold_end(_T: float) -> void:
	if not _gr.is_empty():
		_gr["on"] = false


## True while a hold is drawn.
func gripping() -> bool:
	return _gr_w > 0.001


## The pose a hold's kind plays (data/anim/clinch.json): the pinned body has its own brace, a tie-up is the even seat (the grade is mixed in over it), the pummel is its hand's, the rest are named.
func _hold_pose_id(kind: String, held_role: bool, P: Dictionary, C: Dictionary) -> String:
	if held_role and C.get("held_poses", {}).has(kind):
		return String(C.held_poses[kind])
	if kind == "tie":
		return String(P.get("seat", ""))
	if kind == "pummel":
		return String(P.get("pummel_" + String(_gr.get("side", "l")), ""))
	return String(P.get(kind, ""))


## The grip fed from the sim (docs/animation/grip-stages.md; data/anim/grip_feed.json). Every frame the hold's read is built from Encounter's DirGrapple.now (mode tell or clinch, role catcher or caught, grip the grade
## this fighter holds, -2 to 2): a catch's tell shows the catcher's reach and the caught nothing, the clinch is the tie-up and the grade mixes the five stages in, the end of the grapple lets the hold go. With the grapple
## off there is no read and nothing plays. The pummel and the end come as cues (`on_grip_pummel`).
func _hold_feed(S: SimState, f, T: float) -> void:
	if not RenderAnim.grip_feed or AnimData.grip_feed.is_empty() or AnimData.clinch.is_empty():
		return
	if not DirGrapple.on():
		return   # no grapple, no read: a hold something else began (a test, a later feed) is left alone
	_feed_from(S, f, DirGrapple.now(S, f), T)


## The read from a grapple state (DirGrapple.now's shape; a seam for the tests): {} ends a hold this feed began.
func _feed_from(S: SimState, f, g: Dictionary, T: float) -> void:
	var fed: bool = bool(_gr.get("fed", false))
	if g.is_empty():
		if fed and bool(_gr.get("on", false)):
			on_hold_end(T)
		return
	var mode: String = String(g.get("mode", ""))
	if mode == "tell" and String(g.get("role", "")) != "catcher":
		return   # the caught shows nothing: a blow can still beat the grab
	var opp = SimRoster.opp(S, f)
	var pi: int = S.fighters.find(opp)
	if pi < 0:
		return
	var kind: String = "reach" if mode == "tell" else "tie"
	var grade: float = float(g.get("grip", 0)) if mode == "clinch" else 0.0
	if fed and bool(_gr.get("on", false)) and String(_gr.get("kind", "")) == kind and int(_gr.get("partner", -1)) == pi:
		_gr["grade"] = grade   # the same hold: only the grade moves, and the layer eases to it
		return
	var grips: Dictionary = AnimData.grip_feed.get("grips", {}).get(kind, {})
	on_hold({"partner": pi, "kind": kind, "role": "holder", "grade": grade, "side": "l", "grips": grips, "fed": true}, T)


## A pummel for the better grip (cue grapple_pummel, text step or sharp): the free hand swims in over the seat, the hand alternating.
func on_grip_pummel(_text: String, T: float) -> void:
	if _gr.is_empty() or not bool(_gr.get("fed", false)) or String(_gr.get("kind", "")) != "tie":
		return
	_gr_pm_side = 1 - _gr_pm_side
	_gr["pm_t"] = T
	_gr["pm_side"] = "l" if _gr_pm_side == 0 else "r"
	debug["grip_pummels"] = int(debug.get("grip_pummels", 0)) + 1


## The grapple's end as a throw (Encounter's cue grapple_end: text throw_across, thrown_up, thrown_down or reversal, the actor the thrower; data/anim/throws.json). The leader has been in his set (the grip stage at two ahead);
## the sim sends the other body on this tick, so the thrower's own sequence (the wave pair3, prefix zq: load, release, follow) plays from here as the release and the follow-through, and the hold lets go over a few ticks
## without the hands chasing the body that has left. `past`: the send went behind him (the stick away), the throw of the other facing. The thrown body is the sim's and the ragdoll's.
func on_grip_throw(text: String, past: bool, T: float) -> void:
	if not RenderAnim.grip_feed or AnimData.throws.is_empty():
		return
	var send: String = ""
	match text:
		"throw_across", "reversal":
			send = "across_away" if past else "across_toward"
		"thrown_up":
			send = "up"
		"thrown_down":
			send = "down"
	if send == "":
		return
	var id: String = String(AnimData.throws.get("sends", {}).get(send, {}).get(pair_key, ""))
	if id == "" or not AnimData.entries.has(id):
		return
	var en: Dictionary = AnimData.entries[id]
	var dur: float = float(en.get("dur", 14))
	# the sim has already sent him on this tick: the sequence is started so that its release lands on it, and the set the hold was in (the load) stands behind it, fading with the hold
	var lead: float = float(en.phases[0].get("ticks", 0)) * DT
	_seq = {"id": id, "t0": T - lead, "dur": dur * DT, "wt": 0.6 if RenderAnim.reduced_motion else 1.0, "fit": true}
	if not _gr.is_empty():
		_gr["on"] = false
		_gr["thrown"] = true
	debug["grip_throws"] = int(debug.get("grip_throws", 0)) + 1


func _grip_layer(S: SimState, f, dt: float) -> void:
	var C: Dictionary = AnimData.clinch
	if C.is_empty() or not RenderAnim.grip_layer or _gr.is_empty():
		_gr_w = 0.0
		return
	var ramp: float = maxf(float(C.get("ramp_ticks", 6)), 1.0)
	if _gr.get("on", true) == false and RenderAnim.grip_feed and not AnimData.grip_feed.is_empty() and bool(_gr.get("fed", false)):
		ramp = maxf(ramp, float(AnimData.grip_feed.get("release_ticks", 10)))
		if bool(_gr.get("thrown", false)):
			ramp = maxf(float(AnimData.grip_feed.get("throw_release_ticks", 6)), 1.0)   # the other body has left: the hands let go sooner, and do not chase him
	var want: float = 1.0 if bool(_gr.get("on", false)) else 0.0
	_gr_w = move_toward(_gr_w, want, dt * 60.0 / ramp)
	if _gr_w <= 0.001 and want <= 0.0:
		_gr = {}
		_gr_w = 0.0
		return
	var pi: int = int(_gr.get("partner", -1))
	if pi < 0 or pi >= S.fighters.size() or S.fighters[pi] == f:
		return
	var opp = S.fighters[pi]
	var oaf: AnimFighter = RenderAnim.fighter(S, opp)
	if oaf.version == 0:
		return
	var w: float = _gr_w * (0.6 if RenderAnim.reduced_motion else 1.0)
	var kind: String = String(_gr.get("kind", "tie"))
	if kind == "tow":
		if _tow_on():
			return   # the moving pair poses late, over the flight and ground layers (_tow_layer)
		kind = "tie"
	# the two bodies pass in depth by a few units (render only: the sim's plane is flat), the lower slot nearer the camera, so two arms reaching across do not pass through one another
	root_off.z += float(C.get("depth_offset", 0.0)) * (1.0 if slot < pi else -1.0) * w
	var P: Dictionary = C.get("poses", {})
	var held_role: bool = String(_gr.get("role", "holder")) == "held"
	# the pose of the kind: a tie-up is the even seat mixed toward the ahead or the behind pose by the grade; the pummel is its own hand's; the pinned body has its own brace
	var pid: String = _hold_pose_id(kind, held_role, P, C)
	var F: Dictionary = AnimData.grip_feed if RenderAnim.grip_feed else {}
	var ku: float = 1.0
	if _gr.has("from"):
		ku = smoothstep(0.0, maxf(float(F.get("kind_ticks", 6)), 1.0) * DT, S.T - float(_gr.get("k_t0", 0.0)))
		if ku < 1.0:
			var opid: String = _hold_pose_id(String(_gr.from), held_role, P, C)
			if opid != "" and AnimData.pose_exists(opid):
				_mix_pose(AnimData.pose(opid), w)
	if pid != "" and AnimData.pose_exists(pid):
		_mix_pose(AnimData.pose(pid), w * ku)
	if kind == "tie" and not held_role:
		# the five stages: the grade the sim gives eases a step at a time, so the bodies walk from one to the next
		_gr_gs = move_toward(_gr_gs, float(_gr.get("grade", 0.0)), dt * 60.0 / maxf(float(F.get("grade_ticks", 8)), 1.0))
		var g: float = clampf(_gr_gs / 2.0, -1.0, 1.0)
		var gid: String = String(P.get("ahead" if g > 0.0 else "behind", ""))
		if absf(g) > 0.001 and AnimData.pose_exists(gid):
			_mix_pose(AnimData.pose(gid), w * absf(g))
		if not F.is_empty():
			# the last step of each end: the leader sets his hips (the throw can only come from here), the one two behind caves
			var top: float = smoothstep(0.5, 1.0, absf(g))
			var eid: String = String(F.get("set_pose", "")) if g > 0.0 else String(F.get("cave_pose", ""))
			if top > 0.001 and AnimData.pose_exists(eid):
				_mix_pose(AnimData.pose(eid), w * top)
			# a pummel: the free hand swims in over the seat for a few ticks, in and out smoothly
			if _gr.has("pm_t"):
				var PM: Dictionary = F.get("pummel", {})
				var pt: float = (S.T - float(_gr.pm_t)) / DT
				var pin: float = maxf(float(PM.get("in_ticks", 4)), 1.0)
				var phold: float = float(PM.get("hold_ticks", 3))
				var pout: float = maxf(float(PM.get("out_ticks", 6)), 1.0)
				var pe: float = smoothstep(0.0, pin, pt) * (1.0 - smoothstep(pin + phold, pin + phold + pout, pt))
				var pmid: String = String(P.get("pummel_" + String(_gr.get("pm_side", "l")), ""))
				if pe > 0.001 and AnimData.pose_exists(pmid):
					_mix_pose(AnimData.pose(pmid), w * pe * float(PM.get("w", 0.8)))
	# the grips: each hand onto its region of the partner (not once he has been thrown: the hands would chase him through the air)
	for hand in (_gr.get("grips", {}) if not bool(_gr.get("thrown", false)) else {}):
		_grip_one(S, f, opp, oaf, String(hand), String(_gr.grips[hand]), w)


static func _tow_on() -> bool:
	return bool(AnimData.clinch.get("tow", {}).get("enabled", false))


## The moving pair (data/anim/clinch.json tow). Laid late, over the flight, ground and recoil layers, so the pair has one lean and no other: the holder's drive and
## the caught's tow (the standing seat when still or flown backwards), the hands on their regions, then both drawn bodies turned as one about the point between them
## by the pair's climb or dive. The hands are solved upright, so the one turn keeps them on. Render only.
func _tow_layer(S: SimState, f, dt: float) -> void:
	_tow_R = Quaternion.IDENTITY
	if _gr.is_empty() or String(_gr.get("kind", "")) != "tow" or _gr_w <= 0.001 or not _tow_on() or not RenderAnim.grip_layer:
		_tow_u = 0.0
		_tow_tilt = 0.0
		return
	var pi: int = int(_gr.get("partner", -1))
	if pi < 0 or pi >= S.fighters.size() or S.fighters[pi] == f:
		return
	var opp = S.fighters[pi]
	var oaf: AnimFighter = RenderAnim.fighter(S, opp)
	var C: Dictionary = AnimData.clinch.tow
	var w: float = _gr_w
	var held_role: bool = String(_gr.get("role", "holder")) == "held"
	var face: float = -vface if held_role else vface   # the way the holder faces
	var vx: float = 0.5 * (float(f.vx) + float(opp.vx))
	var vy: float = 0.5 * (float(f.vy) + float(opp.vy))
	var speed: float = Vector2(vx, vy).length()
	var fly: float = smoothstep(float(C.drive_from), float(C.drive_full), speed)
	var driving: float = fly if vx * face >= -0.25 * speed else 0.0
	_tow_u = move_toward(_tow_u, driving, dt * 60.0 / maxf(float(C.pose_ticks), 1.0))
	_mix_pose(AnimData.pose(String(C.stand_held if held_role else C.stand)), w)
	_mix_pose(AnimData.pose(String(C.held if held_role else C.holder)), w * _tow_u)
	root_off *= 1.0 - w
	root_off.z += float(AnimData.clinch.get("depth_offset", 0.0)) * (-1.0 if held_role else 1.0) * w   # the holder nearer the camera: the hands show on the caught
	# the one lean: the climb or the dive of the pair, mirrored for a pair flying left
	var way: float = signf(vx) if absf(vx) > float(C.drive_from) else face
	var most: float = deg_to_rad(float(C.tilt_max_deg))
	var phi: float = clampf(atan2(vy, absf(vx)), -most, most) * way * fly
	_tow_tilt = move_toward(_tow_tilt, phi, dt * 60.0 * deg_to_rad(float(C.tilt_step_deg)))
	if RenderAnim.debug_checks:
		debug["tow"] = [_tow_u, _tow_tilt * w]
	# the hands are solved upright (the partner's points un-turned, _grip_one), and the one turn of both keeps them on
	if not held_role and oaf.version != 0:
		var at: Dictionary = _gr.grips if not (_gr.get("grips", {}) as Dictionary).is_empty() else C.grips
		for hand in at:
			_grip_one(S, f, opp, oaf, String(hand), String(at[hand]), w, float(C.hand_back))
	if absf(_tow_tilt * w) >= 0.001:
		_tow_turn(f, opp, _tow_tilt * w, float(C.pivot_y))


## Both bodies of a moving pair turned as one: this one, about the point between the two, in its own space (the view draws it mirrored and three-quarter on).
func _tow_turn(f, opp, lean: float, pivot_y: float) -> void:
	var th: float = _meet_turn(f)
	var m: float = 1.0 if vface >= 0.0 else -1.0
	var x: float = 0.5 * SimWrap.sdx(f.x, opp.x)
	var mid := Vector3(m * x * cos(th), pivot_y + 0.5 * (float(opp.y) - float(f.y)), -m * x * sin(th))
	var turn := Quaternion(Vector3(sin(th), 0.0, cos(th)), m * lean)
	var pel: Vector3 = root_off + AnimRig.rest_local[1] + hips
	root_off += mid + turn * (pel - mid) - pel
	q[1] = turn * q[1]
	AnimPose.fk(q, hips, gq, gp)
	_full_fk = true
	_tow_R = turn
	_tow_M = mid


## One hand to one region of the partner's body: the wrist goes to the region's point, short of it by `hand_back` of the hand's length, in this body's own model space (the partner's point through the world and back). IK keeps the elbow on the side the pose has it.
func _grip_one(S: SimState, f, opp, oaf: AnimFighter, hand: String, region: String, w: float, back: float = -1.0) -> void:
	var C: Dictionary = AnimData.clinch
	var sk: Dictionary = AnimData.sockets.get("limbs", {}).get("hand", {})
	if sk.is_empty() or not hand.begins_with("hand_"):
		return
	var sfx: String = hand.substr(hand.length() - 1)
	var rp: Vector3 = oaf._region_point(region)
	if oaf._tow_R != Quaternion.IDENTITY:
		rp = oaf._tow_M + oaf._tow_R.inverse() * (rp - oaf._tow_M)   # a turned partner, read upright
	var dx: float = SimWrap.sdx(f.x, opp.x)
	var mx: float = (dx + oaf.vface * rp.x) * vface
	var my: float = (opp.y - f.y) + rp.y
	var ix: Dictionary = AnimRig.index
	var ch: Array = sk["chain"]
	var a: int = ix[String(ch[0]) + "_" + sfx]
	var b: int = ix[String(ch[1]) + "_" + sfx]
	var c: int = ix[hand]
	var tgt := Vector3(mx - (back if back >= 0.0 else float(C.get("hand_back", 0.7))) * float(sk.get("end_len", 6.0)), my, rp.z - root_off.z)
	AnimPose.fk(q, hips, gq, gp)
	_full_fk = true
	var qa0: Quaternion = q[a]
	var qb0: Quaternion = q[b]
	var pole: Vector3 = gp[b]
	AnimPose.ik_limb(q, gq, gp, a, b, c, tgt, pole, 1.0, _rd.shape_key, 0.0, RenderAnim.source_limits)
	q[a] = AnimJoints.slerp_limb(qa0, q[a], w) if AnimJoints.ik_limits else qa0.slerp(q[a], w)
	q[b] = qb0.slerp(q[b], w)
	if RenderAnim.source_limits and AnimJoints.ik_limits:
		if AnimJoints.bone_excess(q, a, _rd.shape_key) > 0.0:
			AnimJoints.clamp_bone(q, a, _rd.shape_key)
		if AnimJoints.bone_excess(q, b, _rd.shape_key) > 0.0:
			AnimJoints.clamp_bone(q, b, _rd.shape_key)
	AnimPose.fk(q, hips, gq, gp)
	var gap: float = (tgt - gp[c]).length()
	debug["grip_gap_max"] = maxf(float(debug.get("grip_gap_max", 0.0)), gap) if w > 0.95 else float(debug.get("grip_gap_max", 0.0))
	debug["grips"] = int(debug.get("grips", 0)) + 1


## The mid-air skid (docs/animation/ragdoll-physics-paper.md section 3a). The sim's brake state arrives as an `air_brake` event (text start or end, kind the reason, amount the speed): while it is on and the body is flying
## free, he is braced against his own velocity. On the sim's start the weight ramps in over `enter_ticks`; on its end, out over `exit_ticks`.
func on_air_brake(phase: String, _reason: String, _speed: float, _T: float) -> void:
	if phase == "start":
		_ab_on = true
		_ab_speed = -1.0
	elif phase == "end":
		_ab_on = false


## The pose a sliding fighter's feet-first skid is drawn from: his own landing out of the air brake (docs/animation/air-brake-looks-plan.md) for `land_s` seconds after the brake was last on, every other slide the shared `slide.brake`.
func slide_pose_id(S: SimState) -> String:
	var lfo: Dictionary = AnimData.brake.get("fighters", {}).get(_fid, {})
	if RenderAnim.air_brake and lfo.has("land") and S.T - _ab_last_t < float(AnimData.brake.get("land_s", 0.6)) and AnimData.pose_exists(String(lfo.land)):
		return String(lfo.land)
	return "slide.brake"


## True while the skid is drawn (the lead scan reads it: feet leading is right for these frames).
func braking() -> bool:
	return _ab_w > 0.05


## The skid's layer, before the flight lead: the poses mixed in at the weight of the deceleration he is showing, and the lean the lead is to turn the body to (against the way he travels, never head first).
func _air_brake_layer(S: SimState, f, dt: float) -> void:
	var B: Dictionary = AnimData.brake
	if B.is_empty() or not RenderAnim.air_brake:
		_ab_w = 0.0
		_ab_str = 0.0
		_ab_on = false
		return
	if not _ab_on and _ab_w <= 0.0:
		_ab_str = 0.0
		_ab_speed = -1.0   # nothing to show: no speed is tracked until the sim's brake starts
		return
	var flying: bool = (f.state == "launched" or f.state == "dropped") and f.slide <= 0.0
	var v := Vector2(f.vx, f.vy)
	var vmv: Vector2 = _lead_measure(S, f)
	if vmv.length() > v.length() * 1.5:
		v = vmv
	var sp: float = v.length()
	var want: float = 1.0 if (_ab_on and flying) else 0.0
	if _ab_on:
		_ab_last_t = S.T
	var step: float = dt * 60.0 / maxf(float(B.get("enter_ticks", 4)) if want > _ab_w else float(B.get("exit_ticks", 8)), 1.0)
	var was: float = _ab_w
	_ab_w = move_toward(_ab_w, want, step)
	if _ab_w <= 0.001:
		_ab_w = 0.0
		_ab_str = 0.0
		_ab_speed = sp
		return
	var dec: float = maxf(0.0, (_ab_speed - sp) / maxf(dt, 0.0001)) if _ab_speed >= 0.0 else 0.0
	_ab_speed = sp
	var target: float = clampf(dec / float(B.get("decel_ref", 3000.0)), float(B.get("min_w", 0.35)), 1.0)
	if was <= 0.001:
		_ab_str = float(B.get("min_w", 0.35))
	_ab_str += (target - _ab_str) * (1.0 - exp(-dt * 12.0))
	var ids: Dictionary = B.get("poses", {})
	var fo: Dictionary = B.get("fighters", {}).get(_fid, {})   # a fighter's own plant (docs/animation/air-brake-looks-plan.md): open blades or fists
	if fo.has("poses"):
		ids = fo.poses
	var w: float = _ab_w * _ab_str
	if RenderAnim.reduced_motion:
		w *= 0.6
	if _ab_on and flying:
		if AnimData.pose_exists(String(ids.get("enter", ""))):
			_mix_pose(AnimData.pose(String(ids.enter)), w * (1.0 - _ab_w))
		if AnimData.pose_exists(String(ids.get("hold", ""))):
			_mix_pose(AnimData.pose(String(ids.hold)), w * _ab_w)
	elif f.slide > 0.0 and AnimData.pose_exists(String(ids.get("hold", ""))):
		_mix_pose(AnimData.pose(String(ids.hold)), w)   # a landing out of the brake: the plant eases off over the exit ramp, not a snap into the skid
	elif AnimData.pose_exists(String(ids.get("exit", ""))):
		_mix_pose(AnimData.pose(String(ids.exit)), w)
	# the judder of the skid: the arms and the head shudder against the air (friction made visible), more the harder he brakes
	if _ab_on and flying and float(B.get("judder", 0.0)) > 0.0:
		var jt: float = float(B.get("judder", 0.0)) * w * (0.5 if RenderAnim.reduced_motion else 1.0)
		var jph: float = S.T * TAU * float(B.get("judder_hz", 9.0)) + float(slot) * 1.3
		var jx: Dictionary = AnimRig.index
		q[jx["forearm_l"]] = q[jx["forearm_l"]] * Quaternion(Vector3(0, 0, 1), sin(jph) * jt)
		q[jx["forearm_r"]] = q[jx["forearm_r"]] * Quaternion(Vector3(0, 0, 1), sin(jph + 2.1) * jt)
		q[jx["head"]] = q[jx["head"]] * Quaternion(Vector3(0, 0, 1), sin(jph + 4.2) * jt * 0.6)
	var lean: Array = B.get("lean_deg", [18.0, 45.0])
	_ab_aim = deg_to_rad(lerpf(float(lean[0]), float(lean[1]), _ab_str)) * (signf(v.x) if absf(v.x) > 1.0 else 1.0)


## The flight lead (GB-006, docs/animation/pose-pipeline.md 9.23): the sim's body spin halves every 0.5 s and leaves a launched fighter at whatever angle the tumble
## stopped at, still flying at speed: feet first, laid out along the flight line. Once the spin is low and the speed high the whole body turns about its middle (the
## view's pivot) until the head leads along the velocity, never the feet: blown back he flies on his back, head first. Landing into a skid it turns upright. The turn
## `_lead_d` is a world-space angle added to the sim's own (the view's pivot turns by -rot): it chases its aim by the short way, holds when the flight slows and
## is let go when the launch ends. It is the root's rotation and a shift that keeps the middle in place. Read from the sim's state only.
func _lead_layer(S: SimState, f, dt: float) -> void:
	_lead_off = Vector3.ZERO
	if not _rc.is_empty():
		return   # a recoil exit turns the body itself
	var L: Dictionary = AnimData.flight
	if L.is_empty() or not RenderAnim.flight_lead:
		_lead_d = 0.0
		_lead_w = 0.0
		return
	var rate: float = float(L.get("rate", 6.0))
	# the spine's own angle in the pose as it stands (pelvis to head, model space, beta = 0 upright), and on screen with the sim's turn and the turn held
	AnimPose.fk_chain(q, hips, gq, gp, SPINE_CHAIN)
	var ax: Vector3 = gp[5] - gp[1]
	var beta: float = atan2(-ax.x * vface, ax.y)
	var net: float = beta - f.rot + _lead_d
	var gain: float = 0.0
	var aim: float = 0.0
	if f.state == "launched" or f.state == "dropped":
		var v := Vector2(f.vx, f.vy)
		var vmv: Vector2 = _lead_measure(S, f)   # a knockback carries him by position and leaves f.vx small: the motion he has is what he is turned along
		if vmv.length() > v.length() * 1.5:
			v = vmv
		var sp: float = v.length()
		var head_first: float = atan2(-v.x, v.y)   # the spine along the velocity: (-sin a, cos a) = v
		if f.slide > 0.0:
			# landing into a skid: the pose's own lean without the sim's turn (it is easing him upright), only faster; a body the pose lays out along the skid is flown head first
			var lay: float = smoothstep(float(L.lay[0]), float(L.lay[1]), absf(sin(beta)))
			if sp > 1.0:
				# the pose leans against the way he travels (a lip's launch drawn leaning into the facing while the shove carries him backwards): the feet lead, whatever the lean's size, so he is flown head first
				var dot_b: float = (-sin(beta) * v.x + cos(beta) * v.y) / sp
				lay = maxf(lay, smoothstep(-0.2, -0.55, dot_b))
			aim = beta + lay * wrapf(head_first - beta, -PI, PI) if sp > 1.0 else beta
			gain = float(L.get("skid_rate", 20.0)) / maxf(rate, 0.001)
		else:
			var spd: Array = L.speed
			var spn: Array = L.spin
			gain = smoothstep(float(spd[0]), float(spd[1]), sp) * (1.0 - smoothstep(float(spn[0]), float(spn[1]), absf(f.spin)))
			if f.vy < 0.0:
				var st: Array = L.steep
				gain *= 1.0 - smoothstep(float(st[0]), float(st[1]), -f.vy / maxf(absf(f.vx), 1.0))
			aim = head_first
		if _ab_w > 0.01 and RenderAnim.air_brake and f.slide <= 0.0:
			# braking in the air: the body is turned to lean back against the way he travels, not laid out head first
			aim = aim + _ab_w * wrapf(_ab_aim - aim, -PI, PI)
			gain = maxf(gain, float(AnimData.brake.get("lead_rate", 18.0)) / maxf(rate, 0.001) * _ab_w)
		var delta: float = wrapf(aim - net, -PI, PI)
		var fastk: float = 1.0 + 3.0 * smoothstep(float(L.speed[1]), float(L.speed[1]) * 3.0, sp)   # a body flying at 2,000 units a second is aligned in a few ticks, not in a tenth of a second
		if sp > 300.0 and absf(delta) > 1.2 and _ab_w < 0.3:
			# a turn that has to pass through "feet first" on the short way (an upside-down body landing into a skid, turned upright through the horizontal) goes the long way, through head first
			var mid: float = net + delta * 0.5
			var dm: float = (-sin(mid) * v.x + cos(mid) * v.y) / sp
			if dm < -0.5:
				delta -= signf(delta) * TAU
		_lead_d += delta * (1.0 - exp(-dt * rate * gain * fastk))
	else:
		# on his feet or flying free and carried fast (a knockback moves him by position, not by velocity): a body folded or laid out with the feet leading is stood up
		# to a tilt of `tilt` degrees at most; otherwise the turn is let go, back to the sim's own angle, the short way
		var want_d: float = 0.0
		var vm: Vector2 = _lead_measure(S, f)
		var spm: float = vm.length()
		var a0: float = wrapf(beta - f.rot, -PI, PI)
		if spm > 1.0 and absf(a0) < 2.1:
			var cap: float = deg_to_rad(float(L.get("tilt", 35.0)))
			var dot0: float = (-sin(a0) * vm.x + cos(a0) * vm.y) / spm
			var spd2: Array = L.speed
			var g: float = smoothstep(float(spd2[0]), float(spd2[1]), spm) * smoothstep(-0.1, -0.5, dot0)
			want_d = g * (clampf(a0, -cap, cap) - a0)
			gain = g
		var trate: float = float(L.get("tilt_rate", 45.0))   # (quick: a knockback is over in a few frames)
		if AnimData.brake.has("unwind_rate") and _recovering(S, f):
			trate = minf(trate, float(AnimData.brake.unwind_rate))   # a body that has the air back unwinds from its lean over a few ticks, not in two
		_lead_d += (want_d - _lead_d) * (1.0 - exp(-dt * trate))
	_lead_d = wrapf(_lead_d, -PI, PI)
	_lead_w = gain
	debug["lead_probe"] = [rad_to_deg(beta), rad_to_deg(f.rot), rad_to_deg(aim), rad_to_deg(net), gain, f.slide]
	if absf(_lead_d) < 0.0005:
		_lead_d = 0.0
		return
	var phi: float = vface * _lead_d   # a turn of the model about z shows as vface * phi on screen
	q[0] = Quaternion(Vector3(0, 0, 1), phi) * q[0]
	var py: float = float(L.get("pivot_y", 34.0))
	_lead_off = Vector3(py * sin(phi), py * (1.0 - cos(phi)), 0.0)
	root_off += _lead_off
	debug["lead"] = int(debug.get("lead", 0)) + 1
	debug["lead_w"] = gain
	debug["lead_d"] = _lead_d
	debug["lead_phi"] = phi


## The fighter's velocity as the sim moved him over the last tick: a knockback and a rush carry a fighter by position and leave f.vx as it was.
func _lead_measure(S: SimState, f) -> Vector2:
	if S.tick != _lead_tk:
		var gap: int = S.tick - _lead_tk
		if _lead_tk >= 0 and gap > 0 and gap <= 4:
			_lead_vm = Vector2(SimWrap.sdx(_lead_px, f.x), f.y - _lead_py) * (60.0 / float(gap))
		else:
			_lead_vm = Vector2.ZERO
		_lead_tk = S.tick
		_lead_px = f.x
		_lead_py = f.y
	return _lead_vm


## A far taunt's sequence: the shared shrug, or one of his own gestures.
func _is_taunt(id: String) -> bool:
	return id != "" and (id == String(AnimData.agency.get("taunt", {}).get("seq", "")) or id == _taunt_id)


## His own pick (docs/animation/pair-live.md): the key set of a blow from his light or heavy list (every strike of his strike waves, never the tail), walked as go-live
## step 1's lists are: the walk starts at a hash of the exchange and the fighter and takes every third entry (every fifth when the list is a multiple of three), so
## nothing repeats inside ten blows; a two-limb key set is skipped when a limb of its kind is broken; the gated key sets join only while their gate is open. "" when he
## is not one of the pair, the live pair is off, or no key set of his fits.
func _pair_pick(S: SimState, f, ex, ordinal: int, heavy: bool, piece: String = "") -> String:
	if pair_key == "" or not RenderAnim.pair_live or not AnimData.pair_ready(pair_key):
		return ""
	var lst: Dictionary = AnimData.pair_lists[pair_key]
	# the planner's own pick, when the beat carries it (args.piece, "strike.jab": the alchemist's beats will)
	var named: String = AnimData.resolve_strike(pair_key, String(piece))
	if named != "":
		debug["pair_picks"] = int(debug.get("pair_picks", 0)) + 1
		return named
	var which: String = "heavy" if heavy else "light"
	var cand: Array = (lst[which] as Array).duplicate()
	var opp = ex.D if ex.A == f else ex.A
	for g in lst.gated:
		if String(g.weight) != which:
			continue
		var open: bool = false
		match String(g.gate):
			"both_ground":
				open = f.y - WorldWater.floorAt(S, f.x, f.z) < 8.0 and opp != null and opp.y - WorldWater.floorAt(S, opp.x, opp.z) < 8.0
			"striker_air":
				open = f.y - WorldWater.floorAt(S, f.x, f.z) > 20.0
		if open:
			cand.append(String(g.id))
	var n: int = cand.size()
	if n == 0:
		return ""
	var stepw: int = 3 if n % 3 != 0 else 5
	var h: int = _hash(int(ex.n), slot, 11)
	for tries in range(n):
		var id: String = String(cand[(h + stepw * (ordinal + tries)) % n])
		var ks = AnimData.keysets.get(id)
		if ks == null:
			continue
		var two: String = String(ks.get("limb2", ""))
		if two != "" and ((_arm_broken and (two.begins_with("hand") or two.begins_with("elbow"))) or (_leg_broken and (two.begins_with("foot") or two.begins_with("knee")))):
			continue
		debug["pair_picks"] = int(debug.get("pair_picks", 0)) + 1
		return id
	return ""


## ---- the energy press and the pair's own events (data/anim/pair_live.json; docs/animation/pair-live.md). The sim's cues blast_windup, blast_charge, blast_full, blast_cancel and
## buried_blast, its shot_fire and shot_deflect events, and the cues it does not send yet (taunt_close, drop_the_act, regalia_release, energy_shove) start the pose or
## sequence of his own that his role names. Inside an exchange none of them play: a blast press there is a link of the string, drawn by the strike's own poses.
func _en_role(role: String) -> Dictionary:
	if pair_key == "" or not RenderAnim.pair_live:
		return {}
	return AnimData.pair.get("roles", {}).get(pair_key, {}).get(role, {})


func _en_busy(S: SimState, f) -> bool:
	var ex = S.dirS.ex
	return ex != null and (ex.A == f or ex.D == f)


func _en_play_seq(id: String, t0: float) -> void:
	if AnimData.entries.has(id):
		_seq = {"id": id, "t0": t0, "dur": float(AnimData.entries[id].dur) / 60.0, "wt": 0.6 if RenderAnim.reduced_motion else 1.0}
		debug["energy"] = int(debug.get("energy", 0)) + 1


## A pose held and eased: a fresh hold, or (while one is on) a switch to the next pose of the same envelope (the charge to the flash to the release).
func _en_hold(pose: String, T: float, ticks: float, tin: float, tout: float, w: float) -> void:
	if not AnimData.pose_exists(pose):
		return
	var on: bool = _en_t0 >= 0.0 and (_en_t1 < 0.0 or T < _en_t1 + _en_out)
	if on:
		_en_prev = _en_pose
		_en_sw = T
	else:
		_en_prev = ""
		_en_t0 = T
		_en_in = tin
	_en_pose = pose
	_en_t1 = (T + ticks / 60.0) if ticks > 0.0 else -1.0
	_en_out = tout
	_en_w = w * (0.6 if RenderAnim.reduced_motion else 1.0)
	debug["energy"] = int(debug.get("energy", 0)) + 1


func _en_hold_spec(spec: Dictionary, T: float) -> void:
	_en_hold(String(spec.get("pose", "")), T, float(spec.get("ticks", 20)), float(spec.get("in", 0.06)), float(spec.get("out", 0.15)), float(spec.get("w", 0.9)))


func on_blast_cue(kind: String, T: float, S: SimState, f) -> void:
	if not RenderAnim.pair_live or pair_key == "":
		return
	var act: String = String(AnimData.pair.get("cues", {}).get(kind, ""))
	var busy: bool = _en_busy(S, f)
	match act:
		"windup":
			if not busy and _en_role("bolt").has("seq"):
				_en_play_seq(String(_en_role("bolt").seq), T)
		"charge":
			var rc: Dictionary = _en_role("charged")
			if not busy and not rc.is_empty():
				_en_hold(String(rc.get("charge", "")), T, -1.0, 0.12, 0.15, 0.9)
		"full":
			var rf: Dictionary = _en_role("charged")
			if not rf.is_empty() and _en_t0 >= 0.0 and _en_t1 < 0.0:
				_en_hold(String(rf.get("full", "")), T, -1.0, 0.12, 0.15, 0.9)
		"cancel":
			if _en_t0 >= 0.0 and _en_t1 < 0.0:
				_en_t1 = T
		"crater":
			_en_hold_spec(_en_role("crater"), T)
		"volley":
			if not busy and _en_role("volley").has("seq"):
				_en_play_seq(String(_en_role("volley").seq), T)
		"taunt_close":
			var rt: Dictionary = _en_role("taunt_close")
			if f.y - WorldWater.floorAt(S, f.x, f.z) > 20.0 and _en_role("taunt_close_air").has("seq"):   # in the air its first phase needs the ground: his own start for it, in the same 60 ticks
				rt = _en_role("taunt_close_air")
			if rt.has("seq"):
				_en_play_seq(String(rt.seq), T)
				_taunt_id = String(rt.seq)
		"drop_the_act":
			if _en_role("drop_the_act").has("seq"):
				_en_play_seq(String(_en_role("drop_the_act").seq), T)
		"crown_release":
			_en_hold_spec(_en_role("crown_release"), T)
		"shove":
			_en_hold_spec(_en_role("shove"), T)


## A shot left him (`link` the volley's group): its kind picks the role. A bolt is the wind-up's sequence aligned so that its fire beat is the shot; a bolt inside the spray
## gap of his last one is a spray beat; a charged shot's release takes over from the charge.
func on_shot(kind: String, T: float, S: SimState, f, tick: int, link: int) -> void:
	if not RenderAnim.pair_live or pair_key == "" or _en_busy(S, f):
		return
	var role: String = String(AnimData.pair.get("kinds", {}).get(kind, ""))
	if role == "":
		return
	match role:
		"bolt":
			var gap: int = tick - _en_last_bolt
			_en_last_bolt = tick
			if gap >= 0 and gap < int(AnimData.pair.get("spray_gap", 10)) and _en_role("spray").has("seq"):
				_en_play_seq(String(_en_role("spray").seq), T)
			elif _en_role("bolt").has("seq"):
				_en_play_seq(String(_en_role("bolt").seq), T - float(_en_role("bolt").get("wind_ticks", 4)) / 60.0)
		"charged":
			var rr: Dictionary = _en_role("charged").get("release", {})
			if not rr.is_empty():
				_en_hold_spec(rr, T)
		"rain":
			_en_hold_spec(_en_role("rain"), T)
		_:
			if _en_role(role).has("seq"):
				_en_play_seq(String(_en_role(role).seq), T)


## He swatted a shot wild (the wild deflect): the swat, unless the perfect block's own sequence is playing.
func on_deflect(T: float, S: SimState, f) -> void:
	if not RenderAnim.pair_live or pair_key == "" or _en_busy(S, f) or String(_seq.get("id", "")).begins_with("s3."):
		return
	if _en_role("swat").has("seq"):
		_en_play_seq(String(_en_role("swat").seq), T)


## The held energy pose: eased in, held, eased out (an open charge ends in an exchange, a launch, a fall or after 2.5 s: the sim's hold cap is 45 ticks).
func _energy_layer(S: SimState, f, T: float) -> void:
	if _en_t0 < 0.0 or not AnimData.pose_exists(_en_pose):
		return
	if _en_t1 < 0.0 and (T - _en_t0 > 2.5 or f.state == "launched" or f.state == "down" or f.state == "dropped" or _en_busy(S, f)):
		_en_t1 = T
	var wgt: float = smoothstep(0.0, _en_in, T - _en_t0)
	if _en_t1 >= 0.0:
		wgt *= 1.0 - smoothstep(0.0, _en_out, T - _en_t1)
		if T - _en_t1 >= _en_out:
			_en_t0 = -1.0
			_en_t1 = -1.0
			_en_pose = ""
			_en_prev = ""
			return
	wgt *= _en_w
	if wgt <= 0.001:
		return
	var u: float = smoothstep(0.0, 0.08, T - _en_sw)
	if _en_prev != "" and u < 1.0 and AnimData.pose_exists(_en_prev):
		var pp: AnimPose = AnimData.pose(_en_prev)
		AnimPose.mix(q, pp.q, wgt * (1.0 - u))
		hips = hips.lerp(pp.hips, wgt * (1.0 - u))
		curl = curl.lerp(pp.curl, wgt * (1.0 - u))
	var ap: AnimPose = AnimData.pose(_en_pose)
	AnimPose.mix(q, ap.q, wgt * u)
	hips = hips.lerp(ap.hips, wgt * u)
	curl = curl.lerp(ap.curl, wgt * u)


## The held agency pose: eased in, held, eased out. A charge ends by itself when its exchange starts (the sim begins it at the wind-up), when he falls or at its cap.
func _agency_layer(S: SimState, f, T: float) -> void:
	if not _ag_sq.is_empty():
		if T > float(_ag_sq.t0) + float(_ag_sq.dur) + 0.1:
			_ag_sq = {}
		elif T >= float(_ag_sq.t0):
			_entry_layer(float(_ag_sq.t0), float(_ag_sq.dur), String(_ag_sq.id), T, DT, float(_ag_sq.wt))
	if _ag_t0 < 0.0 or not AnimData.pose_exists(_ag_hold):
		return
	var cfg: Dictionary = AnimData.agency
	if _ag_kind.begins_with("charge_") and (f.rush != null or _lead_measure(S, f).length() > float(cfg.get("charge", {}).get("cut_speed", 300.0))):
		# he is carried off at speed (a rush, a lunge, a knock-back drift or a bounce) with the charge's leaned-back flight pose still held: the pose does not ride a flight at any state, so it is let go at once
		# (the lead scan found him laid out feet first at 718 u/s on the launcher build's heavy)
		_ag_t0 = -1.0
		_ag_t1 = -1.0
		_ag_kind = ""
		return
	if _ag_kind.begins_with("charge_") and _ag_t1 < 0.0:
		var cap: float = float(cfg.get("charge", {}).get(_ag_kind.substr(7), {}).get("max_ticks", 90)) / 60.0
		var ex = S.dirS.ex
		if T - _ag_t0 > cap or f.state == "launched" or f.state == "down" or f.state == "dropped" or (ex != null and (ex.A == f or ex.D == f)):
			_ag_t1 = T
			_ag_fast = f.state == "launched" or f.state == "dropped" or f.state == "down"   # a charge's lean does not ride a flight or a get-up
	var wgt: float = smoothstep(0.0, _ag_in, T - _ag_t0)
	if _ag_t1 >= 0.0:
		var out_t: float = minf(_ag_out, 0.05) if _ag_fast else _ag_out
		wgt *= 1.0 - smoothstep(0.0, out_t, T - _ag_t1)
		if T - _ag_t1 >= out_t:
			_ag_t0 = -1.0
			_ag_t1 = -1.0
			return
	wgt *= _ag_w
	if wgt > 0.001:
		var ap: AnimPose = AnimData.pose(_ag_hold)
		AnimPose.mix(q, ap.q, wgt)
		hips = hips.lerp(ap.hips, wgt)
		curl = curl.lerp(ap.curl, wgt)


## The last stand (docs/architecture/last-stand.md): ready starts his steadying beat in his own shape and the held resolve; end `used` lets the resolve go
## (the signature's own animation takes over), `expired` slumps him.
func on_last_stand(kind: String, t: float, dur: float, end_kind: String) -> void:
	var L: Dictionary = AnimData.last_stand
	if not RenderAnim.last_stand_poses or L.is_empty():
		return
	if kind == "last_stand_ready":
		var sk: String = _rd.shape_key
		var sid: String = String(L.get("ready", {}).get(sk, L.get("ready", {}).get("default", "")))
		if AnimData.entries.has(sid):
			_seq = {"id": sid, "t0": t, "dur": float(AnimData.entries[sid].dur) / 60.0, "wt": 0.6 if RenderAnim.reduced_motion else 1.0}
			debug["last_stand"] = int(debug.get("last_stand", 0)) + 1
		_ls_t0 = t
		_ls_t1 = -1.0
	elif kind == "last_stand_end":
		if _ls_t0 >= 0.0 and _ls_t1 < 0.0:
			_ls_t1 = t
		if end_kind == "expired" and AnimData.entries.has("ls.slump"):
			_seq = {"id": "ls.slump", "t0": t, "dur": float(AnimData.entries["ls.slump"].dur) / 60.0, "wt": 0.6 if RenderAnim.reduced_motion else 1.0}


## The opening's pose from the sim's tick: waiting or falling (the body one narrow line, head first), the landing (a deep compression with one open hand on
## the ground and the head up, held, then up through a half crouch), the staredown (upright and loose, one small beat of character for his shape, then the
## tension in the last stretch before the clock). Reduced motion: no fall and no landing: he drops into frame and stands.
func _intro_layer(S: SimState, f) -> void:
	var I: Dictionary = AnimData.intro
	var tk: float = float(S.tick) / 60.0
	var reduced: bool = RenderAnim.reduced_motion
	var dq: float = 1.0 / 60.0
	if RenderAnim.air_arrival and bool(_intro.get("air", false)) and I.has("air") and AnimData.pose_exists("in.hold.air_brake"):
		_intro_air(S, f, tk, dq)
		return
	var set_p: AnimPose = AnimData.pose("in.hold.set")
	var landed: bool = float(_intro.land_t) >= 0.0 and tk >= float(_intro.land_t)
	var pose_in: AnimPose = AnimData.pose("in.hold.fall") if not reduced else set_p
	if not landed:
		AnimPose.mix(q, pose_in.q, 1.0)
		hips = pose_in.hips
		curl = pose_in.curl
		return
	var tl: float = tk - float(_intro.land_t)
	var land_dur: float = float(AnimData.entries["in.land"].dur) / 60.0 if AnimData.entries.has("in.land") else 1.0
	if tl < land_dur and not reduced and AnimData.entries.has("in.land"):
		if tl < 0.12:
			_skip_inertia = true   # the touchdown snaps (the join from the fall is the blow of the landing, not something to ease)
		_entry_layer(float(_intro.land_t), land_dur, "in.land", tk, dq)
		return
	AnimPose.mix(q, set_p.q, 1.0)
	hips = set_p.hips
	curl = set_p.curl
	_intro_stare(S, f, tk, dq)


## The staredown over whatever the body stands (or hovers) in: the tension in the last stretch before the clock and the one small beat of character.
func _intro_stare(S: SimState, f, tk: float, dq: float) -> void:
	var I: Dictionary = AnimData.intro
	var reduced: bool = RenderAnim.reduced_motion
	var st: float = float(_intro.stare_t)
	if st < 0.0:
		return
	# the tension in the last stretch of the staredown
	var tense_p: AnimPose = AnimData.pose("in.hold.tense")
	var lead: float = float(I.get("tense_lead", 1.8))
	var ramp: float = float(I.get("tense_ramp", 0.8))
	var t_end: float = st + float(_intro.stare_dur)
	var tw: float = smoothstep(t_end - lead, t_end - lead + ramp, tk) if not reduced else 0.0
	if tw > 0.001:
		AnimPose.mix(q, tense_p.q, tw)
		hips = hips.lerp(tense_p.hips, tw)
		curl = curl.lerp(tense_p.curl, tw)
	# one small beat of character for his shape, early in the staredown
	var sk: String = String(AnimRagdoll.shape_of.get(String(f.id), AnimRagdoll.shape_of.get("default", "")))
	var beat: Dictionary = I.get("beats", {}).get(sk, {})
	if not beat.is_empty() and not reduced and AnimData.entries.has(String(beat.get("seq", ""))):
		var b0: float = st + float(beat.get("at", 1.0))
		var bd: float = float(AnimData.entries[String(beat.seq)].dur) / 60.0
		if tk >= b0 and tk < b0 + bd + 0.05:
			_entry_layer(b0, bd, String(beat.seq), tk, dq)


## The air arrival (docs/animation/air-arrival.md; World's hovering start): the one who starts in the air falls head first as the other does, turns feet-under and brakes against the air while the sim slows it, stops on
## `entrance_land` with mode "air", gives at the knees once and settles into the air idle. Everything is keyed on the sim's tick (the match clock is frozen). The staredown plays on the upper body only: the legs keep
## hovering. The base pose is held at the air idle, so the clock's hand-over to the fight starts from the pose already drawn. Reduced motion: the air idle from the start.
func _intro_air(S: SimState, f, tk: float, dq: float) -> void:
	var A: Dictionary = AnimData.intro.air
	var idle: AnimPose = AnimData.pose("stance.air")
	var reduced: bool = RenderAnim.reduced_motion
	var land_t: float = float(_intro.land_t)
	var landed: bool = land_t >= 0.0 and tk >= land_t
	_ia_snap = not landed or (tk - land_t) * 60.0 < float(A.give_ticks) + float(A.settle_ticks)   # the curves here are the easing for the fall and the stop; the wait and the staredown ease their joins as on the ground
	if not landed:
		if reduced:
			_set_pose(idle)
			return
		var fall_t: float = float(_intro.fall_t)
		var u: float = clampf((tk - fall_t) / float(_intro.fall_dur), 0.0, 1.0) if fall_t >= 0.0 else 0.0
		var turn: Array = A.turn
		var brake: Array = A.brake
		_set_pose(AnimData.pose("in.hold.fall"))
		_mix_pose(AnimData.pose("in.hold.air_turn"), smoothstep(float(turn[0]), float(turn[1]), u))
		_mix_pose(AnimData.pose("in.hold.air_brake"), smoothstep(float(brake[0]), float(brake[1]), u))
		return
	var n: float = (tk - land_t) * 60.0
	var give: float = float(A.give_ticks)
	var settle: float = float(A.settle_ticks)
	if reduced:
		_set_pose(idle)
	else:
		_set_pose(AnimData.pose("in.hold.air_brake"))
		_mix_pose(AnimData.pose("in.hold.air_give"), smoothstep(0.0, give, n))
		_mix_pose(idle, smoothstep(give, give + settle, n))
	for i in range(AnimRig.N):
		_base[i] = idle.q[i]
	_base_hips = idle.hips
	_base_curl = idle.curl
	_bkey = -1
	# the staredown's tension and beat over the hover: the pelvis and the legs stay as they are
	var keep: Array[Quaternion] = []
	for nm in AIR_LEGS:
		keep.append(q[AnimRig.index[nm]])
	var keep_hips: Vector3 = hips
	_intro_stare(S, f, tk, dq)
	for i in range(AIR_LEGS.size()):
		q[AnimRig.index[AIR_LEGS[i]]] = keep[i]
	hips = keep_hips
	# the float: the same bob the hover has once the clock runs, brought to the clock's own value over the last half second
	var ph: float = float(slot) * 1.3
	var bob: float = sin(tk * TAU * 0.7 + ph)
	if float(_intro.stare_t) >= 0.0:
		var t_end: float = float(_intro.stare_t) + float(_intro.stare_dur)
		bob = lerpf(bob, sin(ph), smoothstep(t_end - 0.5, t_end, tk))
	hips.y += bob * 1.4 * _rd_amp() * smoothstep(give, give + settle, n)


## The opening's events (docs/architecture/intro-phase.md), at their own tick in seconds: the match clock is frozen, so this is the only time there is. `lift` is the fall event's end height over the ground under the
## fighter (0 for a ground arrival); `mode` is the landing's own ("air" for one that stops in the air).
func on_intro(kind: String, t: float, dur: float, clock_kind: String, lift: float = 0.0, mode: String = "") -> void:
	if not RenderAnim.intro_poses or AnimData.intro.is_empty():
		return
	match kind:
		"intro_start":
			_intro = {"on": true, "fall_t": -1.0, "fall_dur": 0.6, "land_t": -1.0, "stare_t": -1.0, "stare_dur": 2.6}
		"entrance_fall":
			if not _intro.is_empty():
				_intro["fall_t"] = t
				_intro["fall_dur"] = maxf(dur, 0.1)
				_intro["air"] = lift > float(AnimData.intro.get("air", {}).get("min_lift", 40.0))
		"entrance_land":
			if not _intro.is_empty():
				_intro["land_t"] = t
				_intro["air"] = mode == "air"
		"staredown_start":
			if not _intro.is_empty():
				_intro["stare_t"] = t
				_intro["stare_dur"] = maxf(dur, 0.5)
		"clock_start":
			_intro = {}


## The side of the body that met the ground at a ground event: the normal is (-slope, 1) over its length, or the event's own nx, ny (World's interior contacts carry them).
func _event_side(e: Dictionary) -> float:
	if e.has("nx") and e.has("ny"):
		return _hit_side(float(e.nx), float(e.ny))
	var sl: float = float(e.get("slope", 0.0))
	var l: float = sqrt(sl * sl + 1.0)
	return _hit_side(-sl / l, 1.0 / l)


## The chain inside a tower (docs/animation/ragdoll-physics-paper.md section 4; Game Design's values in data/anim/chain.json). World's `interior_contact` event arrives for each slab or face the body meets inside a building:
## surface (face, floor, ceiling, wall), the normal nx, ny, vn, vt, keep, punch (the slab broke), k (the contact's number in the chain) and stop (ticks held). The brake is off inside the chain.
func on_interior_contact(e: Dictionary, T: float) -> void:
	var C: Dictionary = AnimData.chain
	if C.is_empty() or not RenderAnim.chain_poses:
		return
	_ab_on = false   # Game Design: the brake is off inside the chain until he lodges or leaves by a face
	var amp: float = _rd_amp()
	var surf: String = String(e.get("surface", "floor"))
	var vn: float = absf(float(e.get("vn", 0.0)))
	var side: float = _event_side(e)
	var red: float = 0.6 if RenderAnim.reduced_motion else 1.0
	debug["chain_contacts"] = int(debug.get("chain_contacts", 0)) + 1
	match surf:
		"ceiling":
			var cc: Dictionary = C.get("ceiling", {})
			var w: float = clampf(vn / float(cc.get("ref", 1800.0)), float(cc.get("min", 0.35)), 1.0) * red
			_rd.crumple(clampf(vn / 2500.0, 0.3, 1.5) * 0.8, amp, side)
			_rd.kick(1, clampf(float(e.get("vt", 0.0)) * vface / 220.0, -9.0, 9.0) * amp)
			var s1: String = String(C.get("poses", {}).get("slam", "ce.slam"))
			var s2: String = String(C.get("poses", {}).get("rebound", "ce.rebound"))
			if AnimData.entries.has(s1) and AnimData.entries.has(s2):
				var d1: float = float(AnimData.entries[s1].dur) / 60.0
				_seq = {"id": s1, "t0": T, "dur": d1, "wt": w}
				_seq_next = {"id": s2, "t0": T + d1, "dur": float(AnimData.entries[s2].dur) / 60.0, "wt": w}
		"floor":
			if bool(e.get("punch", false)):
				# going through a slab: the body folds over its edge for a few ticks and goes on; the streamer and the flail carry it, no pose of its own
				_rd.crumple(clampf(vn / 2500.0, 0.2, 1.0) * 0.5, amp, side)
				_rd.kick(1, -3.0 * amp)
			else:
				on_ground_event("bounce", {"vn": vn, "vt": float(e.get("vt", 0.0)), "nx": float(e.get("nx", 0.0)), "ny": float(e.get("ny", 1.0)), "surface": "paving"}, T)
		"face":
			# the building's face: a hard stop (Game Design: 15 ticks) before he goes through or comes off it
			_rd.crumple(clampf(vn / 2500.0, 0.3, 1.5), amp, side)
			var stop: int = int(e.get("stop", int(C.get("face_stop_ticks", 15))))
			if stop > 0 and AnimData.entries.has("gc.bounce"):
				_seq = {"id": "gc.bounce", "t0": T, "dur": float(stop) / 60.0, "wt": 1.0 * red, "fit": true}
		_:
			_rd.crumple(clampf(vn / 2500.0, 0.2, 1.0) * 0.5, amp, side)


## Lodged in a building (World's `lodge` event, held `hold` seconds): the slump, then the climb out and the stand, fitted to the hold and a short climb.
func on_lodge(hold: float, T: float) -> void:
	var C: Dictionary = AnimData.chain
	if C.is_empty() or not RenderAnim.chain_poses:
		return
	_ab_on = false
	var id: String = String(C.get("poses", {}).get("climb", "lg.climb"))
	if not AnimData.entries.has(id):
		return
	var climb: float = float(C.get("lodge_climb_ticks", 20)) / 60.0
	_seq = {"id": id, "t0": T, "dur": maxf(hold, 0.2) + climb, "wt": 0.6 if RenderAnim.reduced_motion else 1.0}
	_seq_next = {}


## A sent body meets a building (docs/animation/wall-body.md; data/anim/wall_body.json). The sim's building_hit from the projectile meeting (sim/core/meet.gd; only it carries `side`) says what happened; the
## body's side of it is drawn here over the flight, after every other layer: the slap or the fold at contact, being held in the wall and working loose, coming off it, and the curl just before.
func on_wall_hit(S: SimState, f, e: Dictionary) -> void:
	var W: Dictionary = AnimData.wall_body
	var kind: String = String(e.get("text", ""))
	var side: String = String(e.get("side", ""))
	var bi: int = int(e.get("b", -1))
	if W.is_empty() or not RenderAnim.wall_body or side == "" or not (W.get("turn", {}) as Dictionary).has(kind) or bi < 0 or bi >= S.buildings.size():
		return
	var b = S.buildings[bi]
	var x: float = float(e.get("x", f.x))
	var toward: float = SimWrap.sdx(x, b.x)   # the wall is on the side of him the building is on
	var yaw: float = 0.0
	if side == "front" or side == "back":   # a face met in depth: his back to it, turned to or from the camera
		yaw = -PI * 0.5 if side == "front" else PI * 0.5
	var k: float = float(e.get("k", 0.0))
	var wk: float = clampf(k / maxf(float(W.get("ref_speed", 2400.0)), 1.0), float(W.get("min_weight", 0.65)), 1.0)
	_wb = {"kind": kind, "t": 0.0, "tk": S.tick, "hold": ceilf(float(e.get("dur", 0.0)) * 60.0), "x": x, "toward": 1.0 if toward >= 0.0 else -1.0, "face": f.face, "yaw": yaw, "wk": wk,
		"rot": float(f.rot), "spun": wrapf(float(f.rot), -PI, PI), "rel": -1.0, "rel_turn": 0.0, "rel_w": 1.0, "w": 0.0}
	_wb_brace = 0.0
	_wb_lean.erase("wall")
	debug["wall_hits"] = int(debug.get("wall_hits", 0)) + 1
	debug["wall_kind"] = kind
	# the body's own give: the middle crumples and the limbs carry on where they were going
	var amp: float = _rd_amp()
	_rd.crumple(clampf(k / 4000.0, 0.2, 0.8), amp, 1.0 if toward * vface >= 0.0 else -1.0)
	if kind == "through" or kind == "bounce" or kind == "glance":
		_rd.kick(1, clampf(k / 1000.0, 1.0, 3.0) * (1.0 if toward * vface >= 0.0 else -1.0) * amp)


## The pose id for a moment of the meeting, from the wall's side of him.
func _wb_pose(name: String, behind: bool) -> String:
	var P: Dictionary = AnimData.wall_body.get("poses", {})
	return String((P.get("back" if behind else "face", {}) as Dictionary).get(name, ""))


## Lay a pose over the body at weight w. The root's lean is blended as an angle that is followed from tick to tick (`key`): a skid or a lie carries the root past a half turn from upright, and a
## shortest-way blend would flip to the other way round there, turning the body in one tick.
func _wb_lay(src: Array[Quaternion], src_hips: Vector3, src_curl: Vector2, w: float, key: String) -> void:
	var under: Quaternion = q[0]
	AnimPose.mix(q, src, w)
	var d: Quaternion = under.inverse() * src[0]
	var a: float = wrapf(2.0 * atan2(d.z, d.w), -PI, PI)
	if _wb_lean.has(key):
		a = float(_wb_lean[key]) + wrapf(a - float(_wb_lean[key]), -PI, PI)
	_wb_lean[key] = a
	q[0] = under * Quaternion(Vector3(0, 0, 1), a * w)
	hips = hips.lerp(src_hips, w)
	curl = curl.lerp(src_curl, w)


## Lay two poses of the meeting, mixed at u (0 to 1), over the body at weight w.
func _wb_mix(a: String, b: String, u: float, w: float) -> void:
	if w <= 0.001 or not AnimData.pose_exists(a):
		return
	var pa: AnimPose = AnimData.pose(a)
	if u <= 0.0 or b == a or not AnimData.pose_exists(b):
		_wb_lay(pa.q, pa.hips, pa.curl, w, "wall")
		return
	var k: float = clampf(u, 0.0, 1.0)
	var pb: AnimPose = AnimData.pose(b)
	var tmp: Array[Quaternion] = AnimPose.identity_q()
	for i in range(AnimRig.N):
		tmp[i] = pa.q[i].slerp(pb.q[i], k)
	_wb_lay(tmp, pa.hips.lerp(pb.hips, k), pa.curl.lerp(pb.curl, k), w, "wall")


## Turn the whole body about the view's turning point by `turn` of the sim's own spin taken back out (the view turns a launched body by -rot about PIVOT_Y).
func _wb_turn(turn: float) -> void:
	var phi: float = turn * (-1.0 if vface < 0.0 else 1.0)
	if absf(phi) <= 0.001:
		return
	var back := Quaternion(Vector3(0, 0, 1), phi)
	var arm: Vector3 = Vector3(0.0, FighterView.PIVOT_Y, 0.0) - (AnimRig.rest_local[1] + hips)
	q[1] = back * q[1]
	root_off = back * root_off + arm - back * arm


## A felled body that rolls in the match is seen to roll (data/anim/slide.json roll): once over about its own length, at the pace of the sim's spin, so a strike of the earth and the sound at each half turn
## lands on a body that is half way or all the way over. The arms lag behind, loose. Never a second turn and never end over end. Stopped part way: past a quarter turn it finishes the turn (a heavy body carries on), short of that it rocks back. At rest it lies as before.
func _roll_layer(S: SimState, f) -> void:
	var C: Dictionary = AnimData.slide.get("roll", {})
	if C.is_empty() or not RenderAnim.roll_over or f.hd == null or _hd_limp <= 0.001:
		_ro_on = false
		_ro_ang = 0.0
		return
	var step: float = float(clampi(S.tick - _ro_tick, 0, 4))
	_ro_tick = S.tick
	var tumbling: bool = f.state == "launched" and f.tumbleT >= 0 and not f.slideFeet
	if tumbling and (_ro_on or f.slide > 0.0):
		if not _ro_on:
			_ro_on = true
			_ro_rot = float(f.rot)
			_ro_ang = 0.0
			_ro_dir = 1.0 if f.vx * vface > 0.0 else -1.0
		_ro_ang = minf(_ro_ang + absf(wrapf(float(f.rot) - _ro_rot, -PI, PI)), TAU)
		_ro_rot = float(f.rot)
	else:
		_ro_on = false
		if _ro_ang > 0.0 and _ro_ang < TAU:
			var to: float = TAU if _ro_ang >= 0.5 * PI else 0.0
			_ro_ang = move_toward(_ro_ang, to, step * PI / maxf(float(C.settle_ticks), 1.0))
	debug["roll_over"] = _ro_ang
	if _ro_ang <= 0.001 or _ro_ang >= TAU - 0.001:
		return
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var gp := PackedVector3Array()
	gp.resize(AnimRig.N)
	AnimPose.fk(q, hips, gq, gp)
	var pel: int = AnimRig.index["pelvis"]
	var axis: Vector3 = (gp[AnimRig.index["spine_2"]] - gp[pel]).normalized()
	var turn := Quaternion(axis, _ro_dir * _ro_ang)
	var lag := Quaternion(axis, -_ro_dir * float(C.arm) * sin(0.5 * _ro_ang))
	for bone in ["upper_arm_l", "upper_arm_r"]:
		var i: int = AnimRig.index[bone]
		var pq: Quaternion = gq[AnimRig.parent[i]]
		q[i] = pq.inverse() * lag * pq * q[i]
	var pp: Quaternion = gq[AnimRig.parent[pel]] if AnimRig.parent[pel] >= 0 else Quaternion.IDENTITY
	q[pel] = pp.inverse() * turn * pp * q[pel]
	root_off.y += float(C.lift) * absf(sin(_ro_ang))   # shoulders and hips pass under it


## The performed slide (docs/animation/slide-performance.md): a fight the body is having with the ground. Beats go by the speed he has left, not the clock, and the failed try falls on a real
## crest of the ground under his leading heel. Only the pose differs: how far and how fast he slides, and when control returns, stay the sim's. Reads, never writes.
func _slide_layer(S: SimState, f, dt: float) -> void:
	var C: Dictionary = AnimData.slide
	if C.is_empty() or not RenderAnim.slide_proud or not (RenderAnim.slide_all or (C.who as Array).has(String(f.id))):
		_sp_beat = ""
		_sp_was = false
		_sp_w = 0.0
		return
	var m: float = -1.0 if vface < 0.0 else 1.0
	# every body (slide_all): a beaten pack body, or a downed seat, is limp, and still slides as one: over the limp pose, with no try to stand and no brace
	var beaten: bool = RenderAnim.slide_all and f.hd != null and int(f.hd.phase) in [6, 7]
	var limp_w: float = 0.0 if beaten else _hd_limp
	var sliding: bool = f.state == "launched" and f.slide > 0.0 and not f.slideFeet and f.embedT <= 0 and limp_w <= 0.001 and S.game.ko == null
	var sk: Variant = skd_stage if not skd_stage.is_empty() else f.get("skd")   # the skid's ways out (Simulation's state, never written here)
	var lad: bool = RenderAnim.slide_ladder and sk != null and not bool(sk.get("no")) and not beaten
	var open: bool = lad and bool(sk.get("open"))   # a let-go would get him up
	var fall_t: int = int(sk.get("fallT")) if lad else 0
	var stop_t: int = int(sk.get("stopT")) if lad else 0
	# the take-off (the-skid.md §2): its own layer while the sim counts it (offT the ticks left on the ground, then flyT the ticks of the climb left)
	var off_e: int = -1
	if RenderAnim.slide_takeoff and sk != null:
		var ot: int = int(sk.get("offT")) if sk.get("offT") != null else 0
		var ft: int = int(sk.get("flyT")) if sk.get("flyT") != null else 0
		if ot > 0:
			off_e = int(C.off_ground) - ot
		elif ft > 0:
			off_e = int(C.off_ground) + int(C.off_climb) - ft
	if off_e >= 0:
		_off_e = off_e
		_off_tick = S.tick
		_off_layer(S, f, off_e, 1.0)
		return
	if _off_on:   # over, or cut short (knocked out, a wall, water, another blow): eased out of the last shape, never snapped
		var back: int = S.tick - _off_tick
		if back >= 0 and back < int(C.off_back):
			_off_layer(S, f, _off_e, 1.0 - smoothstep(0.0, float(C.off_back), float(back)))
			return
		_off_on = false   # and the skid it came from is finished with
		_sp_beat = ""
		_sp_w = 0.0
		_sp_was = false
	# the tumble partway (§1). The sim (or a film) counts `over_sim_ticks`; the picture takes `over_ticks`, so that the boots get a hit of their own after the shoulders'. Latched at the knock.
	var over_t: int = 0
	if RenderAnim.slide_tumble:
		var left: int = over_stage if over_stage >= 0 else (int(sk.get("tumbleT")) if sk != null and sk.get("tumbleT") != null else 0)
		if left > _over_left:
			_over_from = S.tick - (int(C.over_sim_ticks) - mini(left, int(C.over_sim_ticks)))
		_over_left = left
		if _over_from >= 0:
			var gone_: int = S.tick - _over_from
			if gone_ >= 0 and gone_ < int(C.over_ticks) and f.state == "launched":
				over_t = int(C.over_ticks) - gone_
			else:
				_over_from = -1
	_sp_fall0 = 0 if fall_t <= 0 else maxi(_sp_fall0, fall_t)
	var un: bool = (RenderAnim.slide_untouched or lad) and not beaten   # the skid nobody answers: no try and no fall (those come with their own event), and the ground moves the body
	if sliding and not _sp_was:   # once a journey: a hop off a crest or a second touch carries on from the beat he was in
		_sp_dir = 1.0 if f.vx > 0.0 else -1.0
		_sp_v0 = float(f.slide)
		_sp_touch = maxf(_sp_touch, _sp_v0)
		var backwards: bool = _sp_dir * m < 0.0   # he travels behind himself, boots toward the foe: the shapes are drawn for that
		_sp_beat = ("short" if _sp_v0 < float(C.short_below) and not beaten else "flat") if backwards else ""
		_sp_prev = _sp_beat
		_sp_u = 1.0
		_sp_bt = S.T
		_sp_x = f.x
		_sp_gt = 0.0
		_sp_snap = true   # the first touch is a blow from the ground: the shape is there on that frame
		_sg_on = false   # a new journey: the ground is read afresh from here
		_sp_mood = _mood_of(S, f)   # read once as the slide starts and held to its end (rulings-2026-12-22 section 1)
	_sp_gap = 0.0 if sliding else _sp_gap + dt * 60.0
	if f.state != "launched":
		_sp_touch = 0.0
	var air: bool = not sliding and f.state == "launched" and _sp_gap <= float(C.air_beat_ticks if un else C.gap_ticks) and f.embedT <= 0 and limp_w <= 0.001 and S.game.ko == null
	var lying: bool = f.state == "down" and f.embedT <= 0 and limp_w <= 0.001 and S.game.ko == null and not beaten   # (stopped, a beaten body goes back to lying limp)
	_sp_was = sliding or (_sp_was and (air or lying))
	var hold: bool = _sp_beat != "" and (sliding or air or lying)
	var high: float = float(f.y) - WorldWater.floorAt(S, f.x, f.z)
	var grounded: bool = high <= float(C.air_from)
	_sp_hop = 0.0 if grounded else _sp_hop + dt * 60.0
	if hold and not lying:   # the slide hops: the ground beats need ground under him, and a hop is a beat of its own
		var r: float = float(f.slide) / maxf(_sp_v0, 1.0)
		var ploughing: float = float(f.slide) / maxf(_sp_touch, 1.0)   # the share of the first touch's speed: what holds him down in the cut
		var age: float = (S.T - _sp_bt) * 60.0
		var on: bool = grounded and sliding
		var was_on: bool = _sp_on
		_sp_on = on
		if on:
			_sp_gt += clampf(float(S.tick - _sp_tk), 0.0, 4.0)   # screen time: a hit-stop frame is one the eye has had too
		var seen: bool = _sp_gt >= float(C.min_ticks)   # long enough on the ground to have been seen
		var next: String = ""
		var fallen: String = ""   # the failed stand, from its event alone: up, the feet taken, down on his hip, then flat for what is left of it
		if fall_t > 0:
			var gone: int = _sp_fall0 - fall_t
			fallen = "stand" if gone < int(C.fall_up) else ("pitch" if gone < int(C.fall_over) else "sprawl")
		match _sp_beat:
			"flat":   # the first hop is where he twists round to get his boots under him
				# (every body) the slide itself says whether there is a try: a beaten body never tries, and one too slow at its touch to get up in goes from flat to the brace
				var no_try: bool = RenderAnim.slide_all and _sp_v0 < float(C.try_above)
				if beaten:
					pass   # it lies: every other shape raises the head of a body that is out cold
				elif lad:   # hands down on the way to the knee, one movement, the tick he could get up
					if open and sliding and fall_t <= 0:
						next = "claw"
				elif un or no_try:   # nothing is tried: he ploughs until the speed lets the brace work
					if on and float(f.slide) < float(C.claw_below) and _sp_gt >= float(C.flat_ticks):
						next = "claw"
				elif (not grounded and seen) or (on and ploughing < float(C.turn_at) and _sp_gt >= float(C.flat_ticks)):
					next = "turn"
			"turn":
				if on and ploughing >= float(C.turn_at):
					next = "flat"   # back down from a hop while the ground still passes fast: he lands flat again, in the cut he is ploughing
				elif on and age >= float(C.min_ticks) and ploughing < float(C.stand_at):
					next = "stand"
			"stand":   # the try fails: the ground throws him off it, a crest catches his heel, or the speed beats him
				if seen and not grounded:
					next = "pitch"
				elif on and seen and _sp_crest(S, _sp_x + _sp_dir * float(C.lead), f.x + _sp_dir * float(C.lead), f.z, float(C.crest_rise)):
					next = "pitch"
					debug["sp_crest"] = int(debug.get("sp_crest", 0)) + 1
				elif on and r < float(C.pitch_by) and _sp_gt >= float(C.stand_ticks):
					next = "pitch"
			"pitch":   # over he goes: down on a hip while the ground still passes too fast to stop him
				var slowed: bool = on and not was_on and age >= float(C.min_ticks) - 0.5 and float(f.slide) < float(C.claw_below)   # he comes down already slow: the brace is on the landing itself
				if on and (slowed or age >= float(C.pitch_ticks)):
					next = "claw" if float(f.slide) < float(C.claw_below) else "sprawl"
			"sprawl":
				if on and (seen or not was_on) and float(f.slide) < float(C.claw_below) and not beaten:
					next = "claw"
			"claw" when lad and not open and sliding and stop_t <= 0:   # back down: the offer is gone
				next = "flat"
			"ride" when lad and not open and sliding and stop_t <= 0:
				next = "flat"
			"claw":   # the thing that stops him, late enough to be seen close (docs/camera/slide-framing.md); speeds, not shares, so every tier is the same there
				if on and float(f.slide) < float(C.rise_below) and _sp_gt >= float(C.claw_ticks) and _sp_u >= 1.0:
					next = "ride"
		if over_t > 0:   # going over: the flat shape underneath, the turn laid on it below; nothing else starts
			next = "flat" if _sp_beat != "flat" else ""
		elif lad:
			if fallen != "":
				next = fallen if fallen != _sp_beat else ""
			elif stop_t > 0:   # let go in time: the boots slam in
				next = "stand" if _sp_beat != "stand" else ""
			elif _sp_beat in ["stand", "pitch", "sprawl"]:
				next = "claw" if open and sliding else "flat"   # up from a fall already slow enough: straight round to the knee, with no flat shape for a tick between
		if next == "ride" and _sp_beat != "ride":
			_sp_rv = float(C.rise_below)
		if next != "" and (dt > 0.0 or (on and not was_on)):   # nothing moves on inside a hit-stop, but a touchdown that starts one brings its shape
			var landing: bool = next == "stand" or (not was_on and ((next == "claw" and not (lad and _sp_beat == "flat")) or next == "sprawl" or next == "flat"))   # a touchdown is a blow: the shape is there on that frame, and a hit-stop holds it
			_sp_prev = _sp_beat
			_sp_beat = next
			_sp_bt = S.T
			_sp_u = 1.0 if landing else 0.0
			_sp_gt = 0.0
		_sp_x = f.x
	if _sp_beat == "ride" and sliding and dt > 0.0:   # one stance, sinking as the speed goes
		_sp_rv = move_toward(_sp_rv, minf(float(f.slide), float(C.rise_below)), float(C.ride_ease) * clampf(float(S.tick - _sp_tk), 0.0, 4.0))
	if lying and hold and _sp_beat != "stop":   # stopped: down on a knee and a hand until the sim lets him up; a body stopped before the brace takes the brace first
		_sp_gt += clampf(float(S.tick - _sp_tk), 0.0, 4.0)
		var to: String = "stop"
		if not (_sp_beat in ["claw", "ride", "short"]) or (_sp_beat == "claw" and (_sp_gt < float(C.claw_ticks) or _sp_u < 1.0)):
			to = "claw"
		if to != _sp_beat and dt > 0.0:
			_sp_prev = _sp_beat
			_sp_beat = to
			_sp_u = 0.0
			_sp_gt = 0.0
	_sp_tk = S.tick
	var swing: bool = _sp_beat == "claw" and (_sp_prev in ["pitch", "sprawl"] or ((un or RenderAnim.slide_all) and _sp_prev == "flat"))   # the legs come right round, from thrown past him to dug out ahead: twice the time, and over the ground, not through it
	var through: bool = lad and ((_sp_prev == "flat" and _sp_beat == "claw") or (_sp_prev == "claw" and _sp_beat == "flat"))   # to the knee and back, on the ladder's own times
	var span: float = float(C.swing_ticks if swing else C.blend_ticks)
	if through:
		span = float(C.ladder_up if _sp_beat == "claw" else C.ladder_down)
	_sp_u = move_toward(_sp_u, 1.0, dt * 60.0 / span)
	var want: float = float(C.weight) * (0.6 if RenderAnim.reduced_motion else 1.0) if hold else 0.0
	var touching: bool = grounded or _sp_hop <= float(C.hop_ticks)   # a one-tick bounce is still the ground: fading for it throws the body upright for a frame
	var low_hop: bool = un and _sp_beat in ["flat", "claw", "ride"] and _sp_hop <= float(C.air_beat_ticks)   # in a hop he stays as low as he was: nothing upright
	if not (touching or low_hop or over_t > 0 or (_sp_beat in ["turn", "pitch"] and _sp_hop <= float(C.air_beat_ticks))):
		want *= 1.0 - smoothstep(float(C.air_from), float(C.air_to), high)   # off the ground, the sim's own air shape (the twist and the throw of a hop are beats)
	_sp_w = want if _sp_snap else move_toward(_sp_w, want, dt * 60.0 / float(C.blend_ticks))
	var first: bool = _sp_snap
	_sp_snap = false
	debug["sp_beat"] = _sp_beat if hold else ""
	debug["sp_w"] = _sp_w
	debug["sp_high"] = high
	debug["sp_mood"] = _sp_mood if hold else ""
	if _sp_w <= 0.001 or _sp_beat == "":
		if not hold:
			_sp_beat = ""
		return
	var digging: bool = lad and bool(sk.get("dig")) and hold and not lying and over_t <= 0   # the hands go in when the body is flat again
	var held_lt: bool = lad and (sk.get("down") == true or sk.get("dig") == true)   # LT is on: the ground gives nothing big while it is
	if _dig_w <= 0.001:
		_dig_up = 1.0 if _sp_beat in ["claw", "ride", "stop"] else 0.0
	_dig_w = move_toward(_dig_w, 1.0 if digging else 0.0, dt * 60.0 / float(C.dig_ticks))
	_dig_up = move_toward(_dig_up, 1.0 if _sp_beat in ["claw", "ride", "stop"] else 0.0, dt * 60.0 / float(C.ladder_up))
	_sg_calm = move_toward(_sg_calm, 1.0 if held_lt else 0.0, dt * 60.0 / float(C.dig_ticks))
	var pa: AnimPose = _sp_shape(_sp_prev)
	var pb: AnimPose = _sp_shape(_sp_beat)
	if pa == null or pb == null:
		return
	var k: float = smoothstep(0.0, 1.0, _sp_u)
	var tmp: Array[Quaternion] = AnimPose.identity_q()
	for i in range(AnimRig.N):
		tmp[i] = pa.q[i].slerp(pb.q[i], k)
	var hips_at: Vector3 = pa.hips.lerp(pb.hips, k)
	var curl_at: Vector2 = pa.curl.lerp(pb.curl, k)
	if _dig_w > 0.001:   # digging is its own shape, unlike any other on the ground: low while too fast to get up, chest up once a let-go would do it
		var lo: AnimPose = _sp_shape("dig")
		var up: AnimPose = _sp_shape("digup")
		if lo != null and up != null:
			var u: float = smoothstep(0.0, 1.0, _dig_up)
			var d: float = smoothstep(0.0, 1.0, _dig_w)
			for i in range(AnimRig.N):
				tmp[i] = tmp[i].slerp(lo.q[i].slerp(up.q[i], u), d)
			hips_at = hips_at.lerp(lo.hips.lerp(up.hips, u), d)
			curl_at = curl_at.lerp(lo.curl.lerp(up.curl, u), d)
	# §4's other two states, while LT has hold and they are still flat: a let-go with the stick up would take off (chest up, coiled), or they are too spent even to get up (on their face). No marker: the body says it.
	var flat_now: bool = RenderAnim.slide_rungs and held_lt and _sp_beat == "flat" and sliding and fall_t <= 0 and stop_t <= 0 and over_t <= 0
	var spent: bool = flat_now and sk.get("tired") == true
	var ready: bool = flat_now and not spent and sk.get("openOff") == true
	_rdy_w = move_toward(_rdy_w, 1.0 if ready else 0.0, dt * 60.0 / float(C.rung_ticks))
	_spent_w = move_toward(_spent_w, 1.0 if spent else 0.0, dt * 60.0 / float(C.rung_ticks))
	for rung in [[_rdy_w, "rdy"], [_spent_w, "trd"]]:
		if float(rung[0]) <= 0.001:
			continue
		var dug: AnimPose = _sp_shape(String(rung[1]) + "_dig")
		if dug == null:
			continue
		var rw: float = smoothstep(0.0, 1.0, float(rung[0]))
		for i in range(AnimRig.N):
			tmp[i] = tmp[i].slerp(dug.q[i], rw)
		hips_at = hips_at.lerp(dug.hips, rw)
		curl_at = curl_at.lerp(dug.curl, rw)
	if over_t > 0:
		var e: float = float(int(C.over_ticks) - mini(over_t, int(C.over_ticks)))
		var mix: Array = _over_mix(C.over_keys, e)
		if not mix.is_empty():
			tmp = mix[0]
			hips_at = mix[1]
			curl_at = mix[2]
		debug["sp_over"] = e
	var limp: Dictionary = {}   # a broken arm still trails: the beat does not take it
	if _arm_broken:
		for n in ["upper_arm_", "forearm_", "hand_"]:
			var bi: int = AnimRig.index[n + ("r" if _hang_right else "l")]
			limp[bi] = q[bi]
	var under: Quaternion = q[0]
	_wb_lay(tmp, hips_at, curl_at, _sp_w, "slide")
	_wb_lean.erase("slide")
	# the beat has its own lean, so the root's turn (a flight's lean, a roll's) goes whole once the beat is in, by the short way round, and the shift that turned it about the body's middle goes with it. Carried
	# at the layer's weight, a body that had rolled right round stayed tipped by what the weight leaves of a turn, and one that kept the shift hung in the air
	# of the weight the layer is going to, which Reduced motion lowers: a settled beat takes the whole turn out. A share of it flipped the body, the drawing underneath and the sim's roll passing the half turn on different ticks
	var full: float = clampf(_sp_w / maxf(float(C.weight) * (0.6 if RenderAnim.reduced_motion else 1.0), 0.01), 0.0, 1.0)
	var back: Quaternion = under.inverse()
	q[0] = under * Quaternion(Vector3(0, 0, 1), wrapf(2.0 * atan2(back.z, back.w), -PI, PI) * full)
	if swing:
		root_off.y += float(C.swing_lift) * sin(PI * k) * _sp_w
	root_off -= _lead_off * full
	for bi in limp:
		q[bi] = limp[bi]
	# along the ground he is on
	var half: float = 30.0
	var rise: float = atan((WorldWater.floorAt(S, f.x + half, f.z) - WorldWater.floorAt(S, f.x - half, f.z)) / (2.0 * half))
	var cap: float = deg_to_rad(float(C.max_deg))
	var lean: float = clampf(rise, -cap, cap) * m * (0.0 if not touching else 1.0 if _sp_beat in ["flat", "turn", "pitch", "sprawl", "claw", "ride", "stop"] else float(C.upright_slope))   # a body standing up stays against the slope; a low one lies along it, its feet on the ground
	_sp_tilt = lean if first else move_toward(_sp_tilt, lean, dt * 60.0 * deg_to_rad(float(C.tilt_ease)))
	var turn := Quaternion(Vector3(0, 0, 1), _sp_tilt * _sp_w)
	var pel: Vector3 = AnimRig.rest_local[1] + hips + root_off
	var arm: Vector3 = Vector3(pel.x, 0.0, 0.0) - (AnimRig.rest_local[1] + hips)
	q[1] = turn * q[1]
	root_off = turn * root_off + arm - turn * arm
	if over_t > 0:
		root_off.y -= _clearance() * full   # set down on its lowest part: it vaults over what is under it
	if un and hold and not lying and over_t <= 0:
		_sg_layer(S, f, dt, grounded, sliding, full, held_lt)
	if lad and hold and not lying and over_t <= 0:
		if _dig_w > 0.001:
			_dig_hands(float(C.dig_deep), full)
		elif sliding or _sp_hop > 0.0:
			_hands_off_ground()
		_lg_hand(S, full)
	_wb_turn(wrapf(float(f.rot), -PI, PI) * full)   # the sim's roll is taken back out, as for a flat body; and last of all: the lean turns about the ground under him as he is drawn, and everything that sets a limb by the ground works before the body is turned


## The breath (§2 and §4): one hard breath and the shoulders drop when stamina is paid (a take-off, a get-up, a fall begins, with the prices on), and quick heavy breathing while he is too spent.
## Laid on top of whatever he is doing, spine, shoulders and head only.
func _breath_layer(S: SimState, f) -> void:
	if not RenderAnim.slide_rungs or AnimData.slide.is_empty():
		return
	var sk: Variant = skd_stage if not skd_stage.is_empty() else f.get("skd")
	if sk == null:
		return
	var C: Dictionary = AnimData.slide
	var ot: int = int(sk.get("offT")) if sk.get("offT") != null else 0
	var st: int = int(sk.get("stopT")) if sk.get("stopT") != null else 0
	var ft: int = int(sk.get("fallT")) if sk.get("fallT") != null else 0
	if S.get("staminaOn") == true and (ot > _br_off or st > _br_stop or ft > _br_fall):
		_br_from = S.tick
	_br_off = ot
	_br_stop = st
	_br_fall = ft
	var lift: float = 0.0    # degrees the chest is raised (negative: slumped)
	var drop: float = 0.0    # degrees the shoulders and head fall forward
	var e: int = S.tick - _br_from if _br_from >= 0 else -1
	if e >= 0 and e < int(C.breath_ticks):
		lift = _curve(C.breath_chest, float(e))
		drop = _curve(C.breath_drop, float(e))
	if _spent_w > 0.001:
		lift += float(C.pant_deg) * sin(TAU * float(S.tick) / float(C.pant_ticks)) * _spent_w
	if absf(lift) < 0.05 and absf(drop) < 0.05:
		return
	AnimPose.fk(q, hips, gq, gp)
	var way: float = 1.0 if gp[AnimRig.index["neck"]].x - gp[AnimRig.index["pelvis"]].x >= -1.0 else -1.0   # which side the head lies: raising the chest turns that way
	if absf(gp[AnimRig.index["neck"]].x - gp[AnimRig.index["pelvis"]].x) < 6.0:
		way = 1.0    # upright, facing +x: breathing in is the chest back, and the drop is forward
	var up := Vector3(0, 0, 1)
	q[AnimRig.index["spine_1"]] = Quaternion(up, deg_to_rad(way * lift * 0.5)) * q[AnimRig.index["spine_1"]]
	q[AnimRig.index["spine_2"]] = Quaternion(up, deg_to_rad(way * lift * 0.5)) * q[AnimRig.index["spine_2"]]
	q[AnimRig.index["neck"]] = Quaternion(up, deg_to_rad(-way * drop)) * q[AnimRig.index["neck"]]
	for n in ["clavicle_l", "clavicle_r"]:
		if AnimRig.index.has(n):
			q[AnimRig.index[n]] = Quaternion(up, deg_to_rad(-way * drop * 0.8)) * q[AnimRig.index[n]]


## A turn or a shape as data: pairs of [tick, value] in order, read straight between them and held past the ends.
func _curve(keys: Array, e: float) -> float:
	for i in range(1, keys.size()):
		if e <= float(keys[i][0]):
			return lerpf(float(keys[i - 1][1]), float(keys[i][1]), clampf((e - float(keys[i - 1][0])) / maxf(float(keys[i][0]) - float(keys[i - 1][0]), 1.0), 0.0, 1.0))
	return float(keys[keys.size() - 1][1])


## The tumble at tick `e`: keys of [tick, shape, pitch, yaw, roll] (yaw and roll may be left off). A key is its shape with the whole body pitched over that far (0: drawn as it is seen), then turned
## flat on the ground (yaw) with a roll about its own length. Over the head is pitch; off the boots it goes round on to the back by yaw and roll together, so it never stands up. Between two keys
## the body turns the short way; into the boots it falls faster and faster. Returns [shape, hips, curl], or nothing if a shape isn't there.
func _over_mix(keys: Array, e: float) -> Array:
	var a: int = 0
	while a < keys.size() - 2 and e > float(keys[a + 1][0]):
		a += 1
	var from: AnimPose = _sp_shape(String(keys[a][1]))
	var to: AnimPose = _sp_shape(String(keys[a + 1][1]))
	if from == null or to == null:
		return []
	var k: float = clampf((e - float(keys[a][0])) / maxf(float(keys[a + 1][0]) - float(keys[a][0]), 1.0), 0.0, 1.0)
	if String(keys[a + 1][1]) == "tum_boots":
		k *= k
	var out: Array[Quaternion] = AnimPose.identity_q()
	for i in range(AnimRig.N):
		out[i] = from.q[i].slerp(to.q[i], k)
	if keys[a].size() > 3 and keys[a + 1].size() > 3:   # both written as angles: turned by number, so the head stays on the flat the whole way round
		var mid: Array = [0.0, "", lerpf(float(keys[a][2]), float(keys[a + 1][2]), k), lerpf(float(keys[a][3]), float(keys[a + 1][3]), k), lerpf(float(keys[a][4]), float(keys[a + 1][4]), k)]
		var bent := AnimPose.new()
		bent.q = out
		out[1] = from.q[1].slerp(to.q[1], k)
		out[1] = _over_attitude(mid, bent)
	else:
		out[1] = _over_attitude(keys[a], from).slerp(_over_attitude(keys[a + 1], to), k)
	return [out, from.hips.lerp(to.hips, k), from.curl.lerp(to.curl, k)]


func _over_attitude(key: Array, shape: AnimPose) -> Quaternion:
	var yaw: float = float(key[3]) if key.size() > 3 else 0.0
	var roll: float = float(key[4]) if key.size() > 4 else 0.0
	return Quaternion(Vector3.UP, deg_to_rad(yaw)) * Quaternion(Vector3(0, 0, 1), deg_to_rad(float(key[2]))) * Quaternion(Vector3(1, 0, 0), deg_to_rad(roll)) * shape.q[1]


## The two slide shapes either side of tick `e` in a list of [tick, shape name], and how far between them: [from, to, k], or nothing if a shape isn't there.
func _shape_at(keys: Array, e: float) -> Array:
	var a: int = 0
	while a < keys.size() - 2 and e > float(keys[a + 1][0]):
		a += 1
	var from: AnimPose = _sp_shape(String(keys[a][1]))
	var to: AnimPose = _sp_shape(String(keys[a + 1][1]))
	if from == null or to == null:
		return []
	return [from, to, smoothstep(0.0, 1.0, (e - float(keys[a][0])) / maxf(float(keys[a + 1][0]) - float(keys[a][0]), 1.0))]


## How far each part of the body reaches past its joint: what rests on the ground.
const _SEAT: Dictionary = {"head": 8.0, "neck": 5.0, "pelvis": 7.0, "hand_r": 3.0, "hand_l": 3.0, "foot_r": 3.0, "foot_l": 3.0, "forearm_r": 3.0, "forearm_l": 3.0, "shin_r": 4.0, "shin_l": 4.0}


## How far the drawn body's lowest part is over the ground it is on (negative: sunk).
func _clearance() -> float:
	AnimPose.fk(q, hips, gq, gp)
	var low: float = 1.0e9
	for n in _SEAT:
		if AnimRig.index.has(n):
			var p: Vector3 = gp[AnimRig.index[n]] + root_off
			low = minf(low, p.y - _ground_at(p.x) - float(_SEAT[n]))
	return low


## The whole body turned about its own middle, head going back and down for a positive angle.
func _turn_body(deg: float) -> void:
	var back := Quaternion(Vector3(0, 0, 1), deg_to_rad(wrapf(deg, 0.0, 360.0)))
	var mid: Vector3 = AnimRig.rest_local[1] + hips + root_off
	var arm: Vector3 = Vector3(mid.x, mid.y, 0.0) - (AnimRig.rest_local[1] + hips)
	q[1] = back * q[1]
	root_off = back * root_off + arm - back * arm


## The take-off (§2): off the ground on the 4th tick, 2 body heights up within 12, the way and the speed of the slide kept. A kick-off: sat down on the heels, both legs driven, the
## body one long leaning line, then handed back to flight. The line leans with the path: flatter for a low take-off (the stick pushed down), more upright for a steep one. Only the pose:
## the path is the sim's. `keep`: under 1 while it eases out.
func _off_layer(S: SimState, f, tick: int, keep: float) -> void:
	var C: Dictionary = AnimData.slide
	var e: float = float(tick)
	if not _off_on:
		_off_on = true
		_off_from = _sp_shape("rdy_dig" if _rdy_w > 0.5 else ("digup" if _dig_w > 0.5 else (_sp_beat if _sp_beat != "" else "flat")))
		_off_tilt = _sp_tilt * _sp_w
		_off_pitch = 0.0
	var shape: Array = _shape_at(C.off_shape, e)
	var load_at: float = float(C.off_shape[0][0])
	if e < load_at and _off_from != null:
		var first: AnimPose = _sp_shape(String(C.off_shape[0][1]))
		shape = [_off_from, first, smoothstep(0.0, 1.0, e / maxf(load_at, 1.0))] if first != null else []
	if shape.is_empty():
		return
	var tmp: Array[Quaternion] = AnimPose.identity_q()
	for i in range(AnimRig.N):
		tmp[i] = shape[0].q[i].slerp(shape[1].q[i], shape[2])
	var fade: float = 1.0 - smoothstep(float(C.off_fade[0]), float(C.off_fade[1]), e)
	var w: float = float(C.weight) * (0.6 if RenderAnim.reduced_motion else 1.0) * fade * keep
	var under: Quaternion = q[0]
	_wb_lay(tmp, shape[0].hips.lerp(shape[1].hips, shape[2]), shape[0].curl.lerp(shape[1].curl, shape[2]), w, "slide")
	_wb_lean.erase("slide")
	var full: float = clampf(w / maxf(float(C.weight), 0.01), 0.0, 1.0)
	var back: Quaternion = under.inverse()
	q[0] = under * Quaternion(Vector3(0, 0, 1), wrapf(2.0 * atan2(back.z, back.w), -PI, PI) * full)
	root_off -= _lead_off * full
	_sp_w = w
	_sp_beat = "off"
	_sp_was = false
	_sp_tilt = _off_tilt * (1.0 - smoothstep(0.0, 4.0, e))   # the slope under him counts while he is on it
	var on_ground: float = 1.0 - smoothstep(2.0, 4.0, e)
	if on_ground > 0.001:
		root_off.y -= _clearance() * on_ground * full
	if e >= float(C.off_ground):
		if keep >= 1.0:
			var climb: float = rad_to_deg(atan2(float(f.vy), maxf(absf(float(f.vx)), 1.0)))
			_off_pitch = lerpf(_off_pitch, clampf((float(C.off_ref_deg) - climb) * float(C.off_follow), -float(C.off_most_deg), float(C.off_most_deg)), 0.35)
		_turn_body(_off_pitch * full)
	_dig_w = 0.0
	_wb_turn(wrapf(float(f.rot), -PI, PI) * full)
	debug["sp_beat"] = "off"
	debug["sp_off"] = e
	debug["sp_w"] = w


## The height of the ground under a point of the drawn body (model space), with the lean the slide layer has put him on.
func _ground_at(x: float) -> float:
	return tan(_sp_tilt * _sp_w) * x


## Digging in: both arms straight down and apart, the hands in to the wrist and dragging, whatever the legs and the back are doing. The near hand trails, the far one reaches the
## other way, so the two read as two from the side; a flat body's chest comes up enough for the arms to show.
func _dig_hands(deep: float, full: float) -> void:
	var w: float = smoothstep(0.0, 1.0, _dig_w) * clampf(full, 0.0, 1.0)
	var arms: Array = ["r", "l"]
	if _arm_broken:
		arms.erase("r" if _hang_right else "l")
	# the shape puts the hands on flat ground: here they are set into the ground that is really under them. First the body comes down as far as the shorter arm needs
	var drop: float = 0.0
	for n in arms:
		AnimPose.fk(q, hips, gq, gp)
		var from: Vector3 = gp[AnimRig.index["upper_arm_" + n]] + root_off
		var at: Vector3 = gp[AnimRig.index["hand_" + n]] + root_off
		var reach: float = (gp[AnimRig.index["forearm_" + n]] - gp[AnimRig.index["upper_arm_" + n]]).length() + (gp[AnimRig.index["hand_" + n]] - gp[AnimRig.index["forearm_" + n]]).length()
		var dx: float = minf(absf(at.x - from.x), reach * 0.8)
		drop = maxf(drop, from.y - (_ground_at(at.x) - deep) - sqrt(reach * reach - dx * dx))
	root_off.y -= clampf(drop, 0.0, 30.0) * w
	for n in arms:
		AnimPose.fk(q, hips, gq, gp)
		var from: Vector3 = gp[AnimRig.index["upper_arm_" + n]] + root_off
		var at: Vector3 = gp[AnimRig.index["hand_" + n]] + root_off
		var to := Vector3(at.x, _ground_at(at.x) - deep, at.z)
		var short: float = clampf(((to - from).length() - (at - from).length()) / 4.0, 0.0, 1.0)
		if short > 0.0:
			q[AnimRig.index["forearm_" + n]] = q[AnimRig.index["forearm_" + n]].slerp(Quaternion.IDENTITY, short * w)
		_sg_point("upper_arm_" + n, "hand_" + n, to - from, w)


## Not digging: no hand touches the ground (a brace shape that plants one lifts it clear), so a hand in the ground can only mean the dig.
func _hands_off_ground() -> void:
	for n in ["r", "l"]:
		AnimPose.fk(q, hips, gq, gp)
		var at: Vector3 = gp[AnimRig.index["hand_" + n]] + root_off
		var clear: float = at.y - _ground_at(at.x)
		if clear >= 22.0:
			continue
		var from: Vector3 = gp[AnimRig.index["upper_arm_" + n]] + root_off
		var u: Vector3 = at - from
		var back: float = signf(u.x) if absf(u.x) > 1.0 else -signf(_sp_dir)
		_sg_point("upper_arm_" + n, "hand_" + n, Vector3(back, 0.15, 0.35 if n == "r" else -0.35), clampf((22.0 - clear) / 8.0, 0.0, 1.0))


## A let-go that does nothing (too fast, the one fall used, forgiven, mid-tumble: the sim's `skid` let_go). docs/design/the-skid.md: 6 ticks, long enough to see.
func on_let_go_nothing(tick: int) -> void:
	_lg_tick = tick
	debug["sp_let_go_nothing"] = int(debug.get("sp_let_go_nothing", 0)) + 1


## The near hand reaches for the ground and is flung back up: over by the sixth tick.
func _lg_hand(S: SimState, full: float) -> void:
	var age: float = float(S.tick - _lg_tick)
	if age < 0.0 or age >= 6.0:
		return
	var tr: float = -_sp_dir * (-1.0 if vface < 0.0 else 1.0)
	var out: float = _sg_env(age, [[0.0, 0.7], [1.0, 1.0], [2.5, 1.0], [3.0, 0.0]]) * full
	var away: float = _sg_env(age, [[2.5, 0.0], [3.0, 1.0], [4.5, 1.0], [6.0, 0.0]]) * full
	var near: String = "r"
	if _arm_broken:
		near = "l" if _hang_right else "r"   # the good arm makes the try
	var side: float = 1.0 if near == "r" else -1.0
	AnimPose.fk(q, hips, gq, gp)
	var to: Vector3 = Vector3(-tr * 0.6, -0.8, 0.45 * side) if out > 0.0 else Vector3(tr * 0.3, 1.0, 0.7 * side)
	var e: float = out if out > 0.0 else away
	_sg_point("upper_arm_" + near, "forearm_" + near, to, e)
	q[AnimRig.index["forearm_" + near]] = q[AnimRig.index["forearm_" + near]].slerp(Quaternion.IDENTITY, clampf(e, 0.0, 1.0))


# ---- the skid nobody answers: the ground moves the body (docs/animation/skid-untouched.md) ----
# The ground is read one body height at a time ahead of the body, before the trench is cut in it. Each place's knock is Game Design's: the speed times the sine of
# how far the ground bends there. When the shoulders, the hips or the boots pass it, that part answers. Render only, no dice: the order is the ground's.

func _sg_at(S: SimState, f, s: float) -> float:
	return WorldWater.floorAt(S, SimWrap.wrap(_sg_x0 + _sp_dir * s), f.z)


## Where a bone's joint is drawn, as a distance along the path (units from the journey's first touch).
func _sg_dist(f, now: float, bone: int) -> float:
	var v: Vector3 = gp[bone] + root_off
	var side: float = -1.0 if vface < 0.0 else 1.0
	var w: Vector2 = Vector2(side * v.x, v.y - FighterView.PIVOT_Y).rotated(-float(f.rot)) + Vector2(0.0, FighterView.PIVOT_Y)
	return now + w.x * _sp_dir


## Turn a bone, and all that hangs from it, about an axis of the body's own space (needs gq from an FK of the pose).
func _sg_turn(name: String, r: Quaternion) -> void:
	var i: int = AnimRig.index[name]
	var up: int = AnimRig.parent[i]
	var pg: Quaternion = gq[up] if up >= 0 else Quaternion.IDENTITY
	q[i] = pg.inverse() * r * pg * q[i]


## Turn a bone in the plane of the picture so that what hangs `toward` it goes up (positive) or down.
func _sg_raise(name: String, end: String, deg: float) -> void:
	var dx: float = gp[AnimRig.index[end]].x - gp[AnimRig.index[name]].x
	_sg_turn(name, Quaternion(Vector3(0, 0, 1), deg_to_rad(deg) * (1.0 if dx >= 0.0 else -1.0)))


## Turn a limb so that its first bone points along `to` (model space), by the share `e` (a negative share goes past, the whip).
func _sg_point(name: String, end: String, to: Vector3, e: float) -> void:
	var u: Vector3 = gp[AnimRig.index[end]] - gp[AnimRig.index[name]]
	if u.length_squared() < 1.0:
		return
	u = u.normalized()
	to = to.normalized()
	var axis: Vector3 = u.cross(to)
	if axis.length_squared() < 1.0e-6:
		return
	_sg_turn(name, Quaternion(axis.normalized(), u.angle_to(to) * e))


## A share by age in ticks: [age, value] points, straight between, 0 outside.
static func _sg_env(age: float, pts: Array) -> float:
	if age < float(pts[0][0]) or age >= float(pts[pts.size() - 1][0]):
		return 0.0
	for i in range(1, pts.size()):
		if age < float(pts[i][0]):
			var a: Array = pts[i - 1]
			var b: Array = pts[i]
			return lerpf(float(a[1]), float(b[1]), (age - float(a[0])) / (float(b[0]) - float(a[0])))
	return 0.0


## The ground's fine grain: a fixed value from -1 to 1 by the place, smooth between places `cell` units apart.
static func _sg_noise(at: float, lane: int) -> float:
	var i: int = int(floor(at))
	var u: float = at - float(i)
	var a: float = float(((i * 374761393 + lane * 668265263) >> 7) & 1023) / 511.5 - 1.0
	var b: float = float((((i + 1) * 374761393 + lane * 668265263) >> 7) & 1023) / 511.5 - 1.0
	return lerpf(a, b, u * u * (3.0 - 2.0 * u))


func _sg_layer(S: SimState, f, dt: float, grounded: bool, sliding: bool, full: float, held_lt: bool = false) -> void:
	var G: Dictionary = AnimData.slide.get("ground", {})
	if G.is_empty() or full <= 0.001:
		return
	var step: float = float(G.station)
	if not _sg_on:
		_sg_on = true
		_sg_x0 = f.x
		_sg_mark = 0.0
		_sg_st = []
		_sg_seen = PackedInt32Array([-1, -1, -1])
		_sg_ev = [null, null, null]
		_sg_roll = 0.0
		_sg_air = 0.0
		_sg_since = S.tick
		_sg_pick(S, f, G)
	var now: float = SimWrap.sdx(SimWrap.wrap(_sg_x0), SimWrap.wrap(float(f.x))) * _sp_dir
	while _sg_mark <= now + step * float(G.ahead):   # ahead of the body: the trench is not cut there yet
		var h0: float = _sg_at(S, f, _sg_mark - step)
		var h1: float = _sg_at(S, f, _sg_mark)
		var h2: float = _sg_at(S, f, _sg_mark + step)
		# the bend here, and which end of him it would catch: an arm or a leg by the place itself, a broken arm always
		var limb: int = 0 if _arm_broken or _sg_noise((_sg_x0 + _sp_dir * _sg_mark) / step, 7) >= 0.0 else 2
		_sg_st.append(Vector3(_sg_mark, sin(atan((h2 - h1) / step) - atan((h1 - h0) / step)), limb))
		_sg_mark += step
	AnimPose.fk(q, hips, gq, gp)
	var parts: Array = ["spine_2", "pelvis", "foot_r"]   # shoulders, hips, boots
	var old: bool = S.tick - _sg_since >= int(G.from_ticks)   # the first touch reads first
	var at_d: Array = [0.0, 0.0, 0.0]
	for k in range(3):
		at_d[k] = _sg_dist(f, now, AnimRig.index[parts[k]])
	for k in range(3):
		var d: float = at_d[k]
		var behind: int = 0   # how many of the others are nearer the front: the answer runs down the body from the end that meets the ground first
		for j in range(3):
			if float(at_d[j]) > d or (float(at_d[j]) == d and j < k):
				behind += 1
		if _sg_seen[k] < 0:   # what is behind it at the start is behind it
			var n: int = 0
			while n < _sg_st.size() and (_sg_st[n] as Vector3).x <= d:
				n += 1
			_sg_seen[k] = n
			continue
		while _sg_seen[k] < _sg_st.size() and (_sg_st[_sg_seen[k]] as Vector3).x <= d:
			var st: Vector3 = _sg_st[_sg_seen[k]]
			var knock: float = float(f.slide) * st.y
			_sg_seen[k] += 1
			if not (old and grounded and sliding and absf(knock) >= float(G.kick)):
				continue
			# one big answer a skid, on its strongest bend (or the first strong one after, if he was off the ground there); every other bend is a small kick
			var kind: String = "kick"
			var index: int = _sg_seen[k] - 1
			var picked: bool = knock * _sg_way > 0.0 and k == (int(st.z) if _sg_way > 0.0 else 1) and index >= _sg_big and (index == _sg_big or absf(knock) >= float(G.catch))
			if not _sg_done and not held_lt and (picked or (k == int(st.z) and knock >= float(G.full))):   # a bend too big to ride out takes it, wherever the reading expected the strongest
				kind = "big"
				_sg_done = true
			elif _arm_broken and k == 0 and knock > 0.0:
				kind = "catch"
			elif knock <= -float(G.catch) and k == 1:
				kind = "lift"
			var cur: Variant = _sg_ev[k]
			if cur != null and S.tick < int(cur[0]) + int(cur[2]) and kind != "big" and (String(cur[3]) == "big" or absf(knock) <= absf(float(cur[1]))):
				continue
			_sg_ev[k] = [S.tick + behind * int(G.ripple_ticks), knock, int((G.big as Dictionary).ticks) if kind == "big" else int((G.ticks as Dictionary)[kind]), kind]
			debug["sg_" + kind] = int(debug.get("sg_" + kind, 0)) + 1
	var ease: float = 0.6 if RenderAnim.reduced_motion else 1.0
	var tr: float = -_sp_dir * (-1.0 if vface < 0.0 else 1.0)   # the model-space x that trails him
	var D: Dictionary = G.deg
	var big_on: bool = false   # while the big one plays, nothing small muddies it
	for k in range(3):
		var be: Variant = _sg_ev[k]
		if be != null and _sg_calm < 0.99 and String(be[3]) == "big" and S.tick >= int(be[0]) and S.tick < int(be[0]) + int(be[2]):
			big_on = true
	for k in range(3):
		var ev: Variant = _sg_ev[k]
		if ev == null or (big_on and String(ev[3]) != "big"):
			continue
		var age: float = float(S.tick - int(ev[0]))
		if age < 0.0 or age >= float(ev[2]):
			continue
		var kind: String = ev[3]
		var amp: float = lerpf(float(G.small), 1.0, clampf((absf(float(ev[1])) - float(G.kick)) / maxf(float(G.full) - float(G.kick), 1.0), 0.0, 1.0)) * full * ease * (1.0 - _sg_calm * (1.0 if kind == "catch" else 0.5))
		var T: float = float(ev[2])
		if kind == "big":
			if _sg_calm < 0.99:
				_sg_answer(G.big, k, float(ev[1]), age, T, tr, full * ease * (1.0 - _sg_calm))
		elif kind == "kick":
			var e: float = _sg_env(age, [[0.0, 0.5], [T * 0.33, 1.0], [T, 0.0]]) * amp
			if k == 0:
				_sg_raise("spine_1", "head", float(D.kick_chest) * e)
				_sg_raise("neck", "head", float(D.kick_head) * e)
			elif k == 1:
				root_off.y += float(G.kick_lift) * e
				_sg_raise("spine_1", "head", -float(D.kick_chest) * 0.5 * e)
				_sg_raise("thigh_l", "foot_l", -float(D.kick_leg) * 0.4 * e)
				_sg_raise("thigh_r", "foot_r", -float(D.kick_leg) * 0.4 * e)
			else:
				_sg_raise("thigh_r", "foot_r", float(D.kick_leg) * e)
				_sg_raise("thigh_l", "foot_l", float(D.kick_leg) * 0.6 * e)
		elif kind == "catch":   # the nearest limb stays behind, stretches out long, whips free
			var e: float = _sg_env(age, [[0.0, 0.45], [T * 0.25, 1.0], [T * 0.6, 1.0], [T * 0.82, -0.3], [T, 0.0]]) * amp
			var near: String = "r"   # the side the camera sees: a catch on the far limb was hidden behind him
			if _arm_broken:
				near = "r" if _hang_right else "l"
			var side: float = 1.0 if near == "r" else -1.0
			if k == 2:
				_sg_point("thigh_r", "shin_r", Vector3(tr, -0.05, 0.12), e)
				q[AnimRig.index["shin_r"]] = q[AnimRig.index["shin_r"]].slerp(Quaternion.IDENTITY, clampf(e, 0.0, 1.0))
			else:
				_sg_point("upper_arm_" + near, "forearm_" + near, Vector3(tr, 0.02, 0.3 * side), e)
				q[AnimRig.index["forearm_" + near]] = q[AnimRig.index["forearm_" + near]].slerp(Quaternion.IDENTITY, clampf(e, 0.0, 1.0) * 0.9)
				_sg_turn("spine_1", Quaternion(Vector3(1, 0, 0), deg_to_rad(float(D.catch_twist)) * side * e))
				if k == 1:   # caught at the hips: they drag and the legs swing on
					root_off.y += float(G.kick_lift) * maxf(e, 0.0)
					_sg_raise("thigh_" + ("l" if near == "r" else "r"), "foot_" + ("l" if near == "r" else "r"), float(D.kick_leg) * e)
		else:   # the lift: legs and hips leave the cut, then a slam back
			var e: float = _sg_env(age, [[0.0, 0.35], [T * 0.3, 1.0], [T * 0.58, 1.0], [T * 0.75, -0.25], [T, 0.0]]) * amp
			root_off.y += float(G.lift) * e
			_sg_raise("spine_1", "head", -float(D.lift_chest) * e)
			_sg_raise("thigh_l", "foot_l", float(D.lift_leg) * e)
			_sg_raise("thigh_r", "foot_r", float(D.lift_leg) * 0.7 * e)
			_sg_raise("upper_arm_l", "hand_l", float(D.lift_arm) * e)
			_sg_raise("upper_arm_r", "hand_r", float(D.lift_arm) * e)
	# the fine grain: head and hands shudder with the place, by what the ground is made of
	if grounded and sliding:
		var sp: float = smoothstep(float(G.grain_from), float(G.grain_full), float(f.slide))
		var surf: String = WorldContact.surfaceAt(S, f.x)
		var amp: float = float((G.grain as Dictionary).get(surf, 0.7)) * sp * full * (0.5 if RenderAnim.reduced_motion else 1.0)
		var at: float = (_sg_x0 + _sp_dir * now) / float(G.grain_cell)
		_sg_turn("neck", Quaternion(Vector3(0, 0, 1), deg_to_rad(float(D.grain_head)) * amp * _sg_noise(at, 1)))
		_sg_turn("forearm_l", Quaternion(Vector3(0, 0, 1), deg_to_rad(float(D.grain_arm)) * amp * _sg_noise(at, 2)))
		_sg_turn("forearm_r", Quaternion(Vector3(0, 0, 1), deg_to_rad(float(D.grain_arm)) * amp * _sg_noise(at, 3)))
	# in a hop: low still, rolled to one side, the limbs trailing
	_sg_roll = move_toward(_sg_roll, 0.0 if grounded or _sp_hop <= 1.0 else 1.0, dt * 60.0 / float(G.roll_ticks))
	if _sg_roll <= 0.001:
		_sg_air = 0.0
	elif _sp_beat == "flat":
		var H: Dictionary = G.drift   # the limbs go on drifting while he is off the ground: never one held shape
		_sg_air = maxf(_sg_air, _sp_hop)
		var dk: float = smoothstep(0.0, float(H.ticks), _sg_air)
		var r: float = smoothstep(0.0, 1.0, _sg_roll) * full * ease
		AnimPose.fk(q, hips, gq, gp)
		_sg_point("upper_arm_l", "forearm_l", Vector3(tr, lerpf(-0.3, 0.9, dk), -0.45), (0.5 + 0.4 * dk) * r)
		_sg_point("upper_arm_r", "forearm_r", Vector3(tr, lerpf(-0.3, -0.6, dk), lerpf(0.45, 0.9, dk)), (0.5 + 0.3 * dk) * r)
		_sg_raise("thigh_l", "foot_l", (float(H.leg) * dk - float(D.lift_leg) * 0.5) * r)
		_sg_raise("thigh_r", "foot_r", -float(H.leg) * 0.4 * dk * r)
		_sg_raise("neck", "head", -float(H.head) * dk * r)
		q[1] = Quaternion(Vector3(1, 0, 0), deg_to_rad(float(G.roll_deg) + float(H.roll) * dk) * r) * q[1]


## The skid's strongest bend, read over the stretch he is likely to cover, before any of it is cut: where its one big answer goes. A rise into the body is preferred
## (a limb can catch on it); a skid with only falls gets the lift there. With neither, the first strong bend he meets takes it.
func _sg_pick(S: SimState, f, G: Dictionary) -> void:
	var B: Dictionary = G.big
	var step: float = float(G.station)
	var v0: float = maxf(_sp_v0, 1.0)
	var reach: float = v0 * v0 / (2.0 * float(B.decel))
	var best_up: float = 0.0
	var best_down: float = 0.0
	var up: int = -1
	var down: int = -1
	for n in range(int(ceil(v0 * float(G.from_ticks) / 60.0 / step)), int(reach * float(B.reach) / step) + 1):
		var at: float = float(n) * step
		var h1: float = _sg_at(S, f, at)
		var w: float = sin(atan((_sg_at(S, f, at + step) - h1) / step) - atan((h1 - _sg_at(S, f, at - step)) / step)) * v0 * sqrt(maxf(1.0 - at / reach, 0.0))
		if w > best_up:
			best_up = w
			up = n
		elif -w > best_down:
			best_down = -w
			down = n
	_sg_done = false
	_sg_way = 1.0
	_sg_big = -1
	if best_up >= float(G.kick):
		_sg_big = up
	elif best_down >= float(G.kick):
		_sg_big = down
		_sg_way = -1.0


## The one big answer: snapped to in two ticks, held while it stretches, whipped past and settled. A limb caught up and behind, the whole body tipped about it and
## dragged toward it, so it reads by the outline at fight distance. `knock` below 0 is the fall: the legs and hips leave the cut high, then slam.
func _sg_answer(B: Dictionary, k: int, knock: float, age: float, T: float, tr: float, amp: float) -> void:
	var e: float = _sg_env(age, [[0.0, 0.55], [2.0, 1.0], [T * 0.6, 1.1], [T * 0.75, -0.35], [T * 0.88, 0.15], [T, 0.0]]) * amp
	var held: float = clampf(e, -1.0, 1.0)
	AnimPose.fk(q, hips, gq, gp)
	if knock < 0.0:
		root_off.y += float(B.lift) * e
		_sg_raise("thigh_l", "foot_l", float(B.leg) * e)
		_sg_raise("thigh_r", "foot_r", float(B.leg) * 0.7 * e)
		_sg_raise("upper_arm_l", "hand_l", float(B.arm) * e)
		_sg_raise("upper_arm_r", "hand_r", float(B.arm) * 0.8 * e)
		q[1] = Quaternion(Vector3(0, 0, 1), deg_to_rad(float(B.tip)) * tr * e) * q[1]
		return
	var near: String = "r"   # the side the camera sees
	if _arm_broken and k == 0:
		near = "r" if _hang_right else "l"
	var far: String = "l" if near == "r" else "r"
	var side: float = 1.0 if near == "r" else -1.0
	if k == 2:   # a leg snags: it is left high and straight behind, the arms are thrown forward, the head end comes up
		_sg_point("thigh_" + near, "shin_" + near, Vector3(tr, float(B.leg_up), 0.12 * side), held)
		q[AnimRig.index["shin_" + near]] = q[AnimRig.index["shin_" + near]].slerp(Quaternion.IDENTITY, clampf(e, 0.0, 1.0))
		_sg_raise("thigh_" + far, "foot_" + far, -float(B.leg) * 0.3 * e)
		_sg_point("upper_arm_l", "forearm_l", Vector3(-tr, 0.6, -0.4), 0.6 * held)
		_sg_point("upper_arm_r", "forearm_r", Vector3(-tr, 0.6, 0.4), 0.6 * held)
	else:   # a hand catches: the arm is left stretched up and behind, the chest is wrenched round after it, the boots kick up
		_sg_point("upper_arm_" + near, "forearm_" + near, Vector3(tr * 0.6, float(B.arm_up), 0.3 * side), held)
		q[AnimRig.index["forearm_" + near]] = q[AnimRig.index["forearm_" + near]].slerp(Quaternion.IDENTITY, clampf(e, 0.0, 1.0))
		_sg_turn("spine_1", Quaternion(Vector3(1, 0, 0), deg_to_rad(float(B.twist)) * side * e))
		_sg_raise("thigh_" + near, "foot_" + near, float(B.leg) * 0.6 * e)
		_sg_raise("thigh_" + far, "foot_" + far, float(B.leg) * 0.3 * e)
		_sg_raise("neck", "head", float(B.head) * e)
	root_off.y += float(B.drag_up) * absf(held)
	root_off.x += float(B.drag) * tr * held
	q[1] = Quaternion(Vector3(0, 0, 1), deg_to_rad(float(B.tip)) * (tr if k == 0 else -tr) * e) * q[1]


## A beat's shape. The ride is three, read by the speed left: fast, half and nearly spent.
func _sp_shape(beat: String) -> AnimPose:
	if beat != "ride":
		var one: String = "sp." + beat + ".k"
		return AnimData.pose(one) if AnimData.pose_exists(one) else null
	if not (AnimData.pose_exists("sp.ride.k") and AnimData.pose_exists("sp.ride_mid.k") and AnimData.pose_exists("sp.ride_low.k")):
		return null
	var half: float = 0.5 * float(AnimData.slide.rise_below)
	var fast: bool = _sp_rv >= half
	var lo: AnimPose = AnimData.pose("sp.ride_mid.k" if fast else "sp.ride_low.k")
	var hi: AnimPose = AnimData.pose("sp.ride.k" if fast else "sp.ride_mid.k")
	var k: float = clampf((_sp_rv - (half if fast else 0.0)) / maxf(half, 1.0), 0.0, 1.0)
	var out := AnimPose.new()
	out.q = AnimPose.identity_q()
	for i in range(AnimRig.N):
		out.q[i] = lo.q[i].slerp(hi.q[i], k)
	out.hips = lo.hips.lerp(hi.hips, k)
	out.curl = lo.curl.lerp(hi.curl, k)
	return out


## Beaten or furious (docs/design/rulings-2026-12-22.md section 1). The one place this file asks: Simulation's shared read (its wounds file) replaces the body of this after the next copy. It
## picks no pose yet, and never a number or when the player can act.
func _mood_of(S: SimState, f) -> String:
	var left: float = SimWounds.vitality(f)
	if S.hordeOn and f.get("maxhp") != null:
		left = minf(left, float(f.hp) / maxf(float(f.maxhp), 1.0))
	if left <= 0.5 and float(f.tier) >= 3.0 and float(f.ki) >= 60.0:
		return "furious"
	return "beaten" if left <= 1.0 / 3.0 else ""


## Is there a crest (a column of the ground higher than both its neighbours) between two places? The ground is straight between columns, so crests are only there.
func _sp_crest(S: SimState, a: float, b: float, z: float, rise: float) -> bool:
	var d: float = SimWrap.sdx(SimWrap.wrap(a), SimWrap.wrap(b))
	var way: int = 1 if d >= 0.0 else -1
	var i0: int = int(floor(SimWrap.wrap(a) / SimConst.COL))
	var n: int = int(absf(d) / SimConst.COL) + 1
	for k in range(1, n + 1):
		var x: float = float(posmod(i0 + k * way, SimConst.NC)) * SimConst.COL
		var g: float = WorldWater.floorAt(S, x, z)
		if g - WorldWater.floorAt(S, SimWrap.wrap(x - SimConst.COL), z) > rise and g - WorldWater.floorAt(S, SimWrap.wrap(x + SimConst.COL), z) > rise:
			return true
	return false


func _wall_layer(S: SimState, f) -> void:
	var W: Dictionary = AnimData.wall_body
	if W.is_empty() or not RenderAnim.wall_body:
		_wb = {}
		return
	var frozen: bool = SimClock.left(S) > 0.0
	var adv: float = 0.0 if frozen else clampf(float(S.tick - _wb_tk), 0.0, 8.0)
	_wb_tk = S.tick
	_wb_brace_layer(S, f, W, adv)
	_wb_roof_layer(S, f, W, adv)
	if _wb.is_empty():
		return
	var kind: String = _wb.kind
	var t: float = float(_wb.t)
	if not frozen:
		t += clampf(float(S.tick - int(_wb.tk)), 0.0, 8.0)
	_wb.t = t
	_wb.tk = S.tick
	var spun: float = float(_wb.spun) + wrapf(float(f.rot) - float(_wb.rot), -PI, PI)   # his turn since, summed, so a part share never jumps at the half turn
	_wb.spun = spun
	_wb.rot = float(f.rot)
	var red: bool = RenderAnim.reduced_motion
	var share: float = float(W.get("turn", {}).get(kind, 0.0))
	var toward: float = _wb.toward
	if kind != "through" and float(_wb.rel) < 0.0 and float(_wb.yaw) == 0.0:
		vface = _wb.face   # against the wall he keeps the way he met it, so the wall stays on the same side of him
	var behind: bool = float(_wb.yaw) != 0.0 or toward * vface < 0.0
	debug["wall_behind"] = behind
	var turn: float = share * spun
	var w: float = 0.0
	var sag: float = 0.0
	var moved: bool = absf(SimWrap.sdx(float(_wb.x), f.x)) > 70.0
	var floored: bool = f.state == "down"
	match kind:
		"embed", "stop":
			var E: Dictionary = W.get(kind, {})
			var hit_n: float = float(E.get("hit_ticks", 3))
			var set_n: float = float(E.get("settle_ticks", 8))
			var pry_n: float = float(E.get("pry_ticks", 0))
			var peel_n: float = maxf(float(E.get("peel_ticks", 12)), 4.0)
			var full: float = float(_wb.hold) if kind == "embed" else float(E.get("slide_ticks", 22))
			pry_n = minf(pry_n, maxf(full - hit_n - set_n, 0.0))
			if float(_wb.rel) < 0.0 and (t >= full or moved or floored):
				_wb.rel = t
				_wb.rel_turn = wrapf(turn, -PI, PI)
				_wb.rel_from = "pry" if pry_n > 0.0 and t >= full - pry_n else "stuck"
			if float(_wb.rel) < 0.0:
				w = 1.0
				if t < hit_n:
					_wb_mix(_wb_pose("hit", behind), "", 0.0, w)
				elif pry_n <= 0.0 or t < full - pry_n:
					_wb_mix(_wb_pose("hit", behind), _wb_pose("stuck", behind), smoothstep(0.0, set_n, t - hit_n), w)
				else:
					_wb_mix(_wb_pose("stuck", behind), _wb_pose("pry", behind), smoothstep(0.0, maxf(pry_n * 0.6, 1.0), t - (full - pry_n)), w)
				sag = float(E.get("sag", 2.0)) * smoothstep(hit_n, hit_n + full * 0.6, t)
				if pry_n > 0.0 and t > full - pry_n and not red:
					var j: float = float(W.get("jitter", 0.0)) * sin(t * 2.1) * smoothstep(full - pry_n, full, t)
					sag += j   # straining against it
			else:
				var u: float = t - float(_wb.rel)
				if floored:
					peel_n = 4.0
				w = 1.0 - smoothstep(3.0, peel_n, u)
				_wb_mix(_wb_pose(String(_wb.get("rel_from", "stuck")), behind), _wb_pose("peel", behind), smoothstep(0.0, 4.0, u), w)
				turn = float(_wb.rel_turn) * w
				sag = float(E.get("sag", 2.0)) * w
				if u >= peel_n:
					_wb = {}
		"bounce", "glance":
			var B: Dictionary = W.get(kind, {})
			var hit_n2: float = float(B.get("hit_ticks", 4))
			var off_n: float = float(B.get("off_ticks", 0))
			var fade: float = maxf(float(B.get("fade_ticks", 12)), 1.0)
			var top: float = float(_wb.wk) * float(B.get("weight", 1.0)) * (0.6 if red else 1.0)
			var from: float = hit_n2 + off_n
			if float(_wb.rel) < 0.0 and (t >= from or floored):
				_wb.rel = t
				_wb.rel_turn = wrapf(turn, -PI, PI)
			var u2: float = 0.0 if float(_wb.rel) < 0.0 else t - float(_wb.rel)
			var left: float = 1.0 - smoothstep(0.0, fade, u2)
			w = top * left
			_wb_mix(_wb_pose("hit", behind), _wb_pose("off", behind) if off_n > 0.0 else "", smoothstep(0.0, maxf(off_n, 1.0), t - hit_n2), w)
			turn = turn if float(_wb.rel) < 0.0 else float(_wb.rel_turn) * left
			if float(_wb.rel) >= 0.0 and u2 >= fade:
				_wb = {}
		"through":
			var T: Dictionary = W.get("through", {})
			var hold_n: float = float(T.get("hold_ticks", 6))
			var fade2: float = maxf(float(T.get("fade_ticks", 12)), 1.0)
			w = float(T.get("weight", 0.9)) * float(_wb.wk) * (0.6 if red else 1.0) * (1.0 - smoothstep(hold_n, hold_n + fade2, t))
			_wb_mix(_wb_pose("burst", behind), "", 0.0, w)
			turn = 0.0
			if t >= hold_n + fade2 or floored:
				_wb = {}
	# once the ground has him (a skid, down), whatever is left of it goes in a few ticks: the landing has its own poses. Read off the skid and the lie, not off "launched": a juggled body, and a body
	# knocked there by a blow that was never a launch, meet buildings too and are held the same
	if not _wb.is_empty() and (f.slide > 0.0 or f.state == "down") and t > 2.0:
		_wb.gnd = float(_wb.get("gnd", 0.0)) + adv
		var keep: float = 1.0 - smoothstep(0.0, 4.0, float(_wb.gnd))
		w *= keep
		turn *= keep
		sag *= keep
		if keep <= 0.0:
			_wb = {}
	root_off *= 1.0 - w
	root_off.y -= sag
	if not _wb.is_empty():
		_wb.w = w
		if float(_wb.yaw) != 0.0:
			q[1] = Quaternion(Vector3(0, 1, 0), float(_wb.yaw) * w) * q[1]
		debug["wall_w"] = w
	else:
		debug["wall_w"] = 0.0
	_wb_turn(turn)


## The last ticks before a face his flight will meet (the sim's own sweep, along this tick's speed): he curls to take it. Read only; with the meeting on.
func _wb_brace_layer(S: SimState, f, W: Dictionary, adv: float) -> void:
	var B: Dictionary = W.get("brace", {})
	var want: float = 0.0
	var free: bool = _wb.is_empty() or (String(_wb.kind) == "through" and float(_wb.t) >= float(W.get("through", {}).get("hold_ticks", 6)))
	if free and S.meetOn and (f.state == "launched" or f.state == "juggled") and f.slide <= 0.0:
		var n: float = float(B.get("ticks", 12))
		var secs: float = n * SimConst.DT
		var x1: float = f.x + f.vx * secs
		var y1: float = f.y + f.vy * secs - 500.0 * secs * secs
		if absf(f.vx) * secs > 1.0:
			var body: Array = WorldLanes.body()
			var list: Array = WorldStructures.along(S, f.x, x1, float(body[0]) + 64.0)
			if not list.is_empty():
				var passed: PackedInt32Array = f.jug.passed if f.state == "juggled" and f.jug != null else PackedInt32Array()   # a building this flight is already through isn't met again
				list = list.filter(func(i): return not WorldSettle.noTarget(S.buildings[i].landmark) and not f.splashed.has(WorldBrunt.MARK_PASS - i) and not passed.has(i))
				var hr: Dictionary = WorldStructures.sweep(S, list, f.x, f.y, f.z, x1, y1, f.z, float(body[0]), float(body[1]), float(body[2]), true)
				if hr.hit and String(hr.face) != "top" and String(hr.face) != "bottom":
					want = clampf((1.0 - float(hr.t)) * 1.6, 0.0, 1.0)
	_wb_brace = move_toward(_wb_brace, want, adv / 3.0) if free else 0.0   # a fresh meeting takes over from the curl at once; after one he went through, it eases like any other
	var awake: float = 1.0 - _hd_limp if RenderAnim.wall_limp else 1.0   # a limp body neither braces for the house ahead nor keeps its balance off a roof
	if _wb_brace * awake > 0.001:
		var w: float = _wb_brace * awake * float(B.get("weight", 0.85)) * (0.6 if RenderAnim.reduced_motion else 1.0)
		var id: String = String(W.get("poses", {}).get("brace", ""))
		if AnimData.pose_exists(id):
			var p: AnimPose = AnimData.pose(id)
			_wb_lay(p.q, p.hips, p.curl, w, "brace")
			root_off *= 1.0 - w
		debug["wall_brace"] = w
	else:
		_wb_lean.erase("brace")
		debug["wall_brace"] = 0.0


## Off a roof's edge out of a slide: the hips drop past it and the hands catch at nothing.
func _wb_roof_layer(S: SimState, f, W: Dictionary, adv: float) -> void:
	if f.slide > 0.0 and S.meetOn:
		_wb_roof = String(WorldStructures.standingAt(S, f.x, f.y + 1.0, f.z).kind) == "roof"
	elif _wb_roof:
		_wb_roof = false
		if f.state == "launched" or f.state == "dropped":
			_wb_off_t = 0.0
	if _wb_off_t < 0.0:
		return
	_wb_off_t += adv
	var n: float = maxf(float(W.get("roof_off_ticks", 22)), 4.0)
	var w: float = (1.0 - smoothstep(n * 0.55, n, _wb_off_t)) * smoothstep(0.0, 8.0, _wb_off_t + 1.0) * (0.6 if RenderAnim.reduced_motion else 1.0)
	if RenderAnim.wall_limp:
		w *= 1.0 - _hd_limp
	debug["wall_roof"] = w
	var id: String = String(W.get("poses", {}).get("roof_off", ""))
	if AnimData.pose_exists(id) and f.state != "down":
		var p: AnimPose = AnimData.pose(id)
		_wb_lay(p.q, p.hips, p.curl, w, "roof")
		root_off *= 1.0 - w
	if _wb_off_t >= n or f.state == "down":
		_wb_off_t = -1.0
		_wb_lean.erase("roof")


func on_ground_event(kind: String, e: Dictionary, T: float) -> void:
	var amp: float = _rd_amp()
	debug["ground_events"] += 1
	var G: Dictionary = AnimData.ground
	var poses_on: bool = RenderAnim.ground_poses and not G.is_empty() and AnimData.entries.has("gc.bounce")
	var surf: float = float(G.get("surface", {}).get(String(e.get("surface", "soil")), 1.0))
	match kind:
		"bounce":
			var vn: float = absf(float(e.get("vn", 0.0)))
			_rd.crumple(clampf(vn / 2500.0, 0.2, 1.5) * 0.6 * surf, amp, _event_side(e))
			# the tangent speed whips the body the way it travels
			_rd.kick(1, clampf(float(e.get("vt", 0.0)) * vface / 220.0, -9.0, 9.0) * amp)
			if poses_on:
				var bw: float = clampf(vn / float(G.get("bounce", {}).get("ref", 1800.0)), float(G.get("bounce", {}).get("min", 0.35)), 1.0) * clampf(surf, 0.6, 1.0)
				_seq = {"id": "gc.bounce", "t0": T, "dur": float(AnimData.entries["gc.bounce"].dur) / 60.0, "wt": bw * (0.6 if RenderAnim.reduced_motion else 1.0)}
				debug["gc_poses"] = int(debug.get("gc_poses", 0)) + 1
		"left_ground":
			var cause: String = String(e.get("cause", ""))
			if poses_on and cause != "bounce" and cause != "":
				var lw: float = clampf(float(e.get("spd", 1000.0)) / float(G.get("launch", {}).get("ref", 2000.0)), float(G.get("launch", {}).get("min", 0.4)), 1.0)
				_seq = {"id": "gc.lip_launch", "t0": T, "dur": float(AnimData.entries["gc.lip_launch"].dur) / 60.0, "wt": lw * (0.6 if RenderAnim.reduced_motion else 1.0)}
				_gc_hold_t1 = T if _gc_hold_t0 >= 0.0 and _gc_hold_t1 < 0.0 else _gc_hold_t1
				debug["gc_poses"] = int(debug.get("gc_poses", 0)) + 1
		"land":
			var lk: String = String(e.get("kind", ""))
			if lk == "slam":
				_rd.crumple(1.0, amp, _event_side(e))
				if poses_on:
					_seq = {"id": "gc.bounce", "t0": T, "dur": float(AnimData.entries["gc.bounce"].dur) / 60.0, "wt": 1.0}
			elif lk == "skid":
				_rd.crumple(0.5, amp)
			elif lk == "tumble":
				_rd.crumple(0.5 * surf, amp, _event_side(e))
				if poses_on and (_gc_hold_t0 < 0.0 or _gc_hold_t1 >= 0.0):
					_gc_hold_t0 = T
					_gc_hold_t1 = -1.0
					var H: Dictionary = G.get("hold", {})
					var spd_k: float = lerpf(float(H.get("slow_k", 1.4)), float(H.get("fast_k", 0.7)), smoothstep(float(H.get("slow_speed", 300.0)), float(H.get("fast_speed", 1500.0)), float(e.get("spd", 800.0))))
					var wear_k: float = 1.0 - float(H.get("worn_loosen", 0.5)) * smoothstep(float(H.get("worn_from", 0.5)), 1.0, maxf(_worn, _brinkp))
					_gc_hold_w = clampf(float(H.get("weight", 0.5)) * spd_k * wear_k, 0.0, float(H.get("max", 0.85)))
					if RenderAnim.reduced_motion:
						_gc_hold_w *= 0.6
					debug["gc_poses"] = int(debug.get("gc_poses", 0)) + 1
		"tumble_end":
			_rd.free = minf(_rd.free, 0.3)
			if _gc_hold_t0 >= 0.0 and _gc_hold_t1 < 0.0:
				_gc_hold_t1 = T
			if poses_on and String(e.get("kind", "")) == "recover" and AnimData.entries.has("gc.tech_flip"):
				_seq = {"id": "gc.tech_flip", "t0": T, "dur": float(AnimData.entries["gc.tech_flip"].dur) / 60.0, "wt": 1.0}
				debug["gc_poses"] = int(debug.get("gc_poses", 0)) + 1
		"journey_end":
			if _gc_hold_t0 >= 0.0 and _gc_hold_t1 < 0.0:
				_gc_hold_t1 = T


func on_cue(kind: String, T: float, t_event: float = -1.0) -> void:
	if RenderAnim.step3_cues and AnimData.cue_map.has(kind):
		var sid: String = String(AnimData.cue_map[kind].get("actor", ""))
		if AnimData.entries.has(sid):
			_seq = {"id": sid, "t0": t_event if t_event >= 0.0 else T, "dur": float(AnimData.entries[sid].dur) / 60.0}
			debug["step3"] = int(debug.get("step3", 0)) + 1
		return
	if AnimData.cue_poses.has(kind) and RenderLook.CUE_POSES.has(kind):
		_cue = {"kind": kind, "t0": T, "dur": float(RenderLook.CUE_POSES[kind].dur)}


## The stagger cue's perfect_block and reversal texts (press-styles.md section 12): the fighter who is staggered (the cue's actor) reels in place for `n` ticks, the step 3 stagger fitted to them (every
## phase scaled together, so the whole reel takes the sim's ticks: a 24-tick sequence at 20 plays at 0.83, a 16-tick one at 1.25). The old stunTicks watch yields to it. Other staggers (flurry, heavy) are the
## stunTicks path, as before.
## The launcher's signal (Encounter's cue `launcher_open`, brawl-plan.md section 10.3; Animation's signal for B): the staggered fighter shows a stagger that is plain to see for the ticks it lasts (`n` the tick
## it ends; `tick` now): knocked back, doubled over and dazed with the arms hanging, then coming up (the fit sequence `lq.open`, wave launch1). The fighter who may launch carries the cue for VFX and the tools.
func on_launcher_open(role: String, text: String, n: int, tick: int, T: float) -> void:
	launcher = {"role": role, "n": n, "text": text, "T": T}
	if role != "target" or not AnimData.entries.has("lq.open") or n <= tick:
		return
	_seq = {"id": "lq.open", "t0": T, "dur": float(n - tick) * DT, "wt": 0.6 if RenderAnim.reduced_motion else 1.0, "fit": true}
	_stun_watch = 0
	debug["launcher_open"] = int(debug.get("launcher_open", 0)) + 1


## The close of the window (`launcher_close`, text used or lapsed): the cue is cleared. A stagger that lapsed ends on its own tick (the fit sequence's last phase brings the head up); a launch that used it is
## the core's own `launch` event.
func on_launcher_close(text: String) -> void:
	launcher = {}
	if text == "used" and String(_seq.get("id", "")) == "lq.open":
		_seq = {}   # the launch has taken him: the stagger look must not hold the body the tumble starts from


## A wind-up the sim names (cue `windup`: text start with `source` the cell, `dur` the ticks, `n` the landing tick; text end with `k` how it ended: 1 thrown, 2 stopped by a blow, 3 lost, 4 a miss). The body
## already winds up from the blow's beat; the cue is kept for VFX and the tools, and a wind-up that ended stopped (2) or lost (3) lets go of its tell at once (the blow's layers end with the beat).
func on_windup(text: String, source: String, dur: float, n: int, k: int, T: float, tick: int = 0) -> void:
	# an `end` on a planted charge says how it ended, on the tick it did: 2 the rival ended it (a launch, a beam, a catch, his blow's stagger), 3 lost with nobody's blow on it and 0 his own doing give way at once; 4 (met nothing) and 1 (thrown) ease away
	if text == "end" and not _cp.is_empty():
		_cp["drop"] = "reach" if (k == 1 or k == 4) else ""
	# 0, a charge he ended himself by doing something else, stores nothing: the press pose, the snap's miss and the pre-strike pose hand over to a wind-up cue, and this one must not take them off the press that ended it
	if text == "end" and k == 0:
		debug["windup_end_k0"] = int(debug.get("windup_end_k0", 0)) + 1
		return
	windup_cue = {"text": text, "source": source, "dur": dur, "n": n, "k": k, "T": T, "tick": tick}
	if text == "interject":
		# a ring guard's interjection (Encounter's one-versus-many): he names the landing tick `n` and his wind-up's length `dur` in ticks; the guard shows it with his own tell, which `_waiting_layer` draws
		var land: float = T + float(maxi(n - tick, 0)) * DT
		interject = {"land": land, "dur": maxf(dur, 6.0) * DT}
		debug["interjections"] = int(debug.get("interjections", 0)) + 1
		return
	if text == "start":
		charge_full_t = -1.0
	var wk: String = "windup_" + text + ("_k" + str(k) if text == "end" else "")
	debug[wk] = int(debug.get(wk, 0)) + 1


## The heavy's charge is full (cue `charge_full`): the held coil is at its deepest and trembles from here to the release (a few hundredths of a unit a tick, no light: the flash is VFX's).
func on_charge_full(T: float) -> void:
	charge_full_t = T


## A wound blow that met nothing (cue `miss`: text gave_ground, reach or dodge; `n` the ticks he is open): the blow goes through empty air and he is off balance and open for those ticks (a fit sequence of
## wave miss1: through, open, recover, one for each word).
## The air tech (cue `tech`; the tenth round's chase: a guard press timed to the chaser's arrival breaks it): the rival throws himself open and then tucks, 14 ticks, a flash at the opening (VFX's).
func on_tech(T: float) -> void:
	tech_cue = T
	debug["techs"] = int(debug.get("techs", 0)) + 1
	if AnimData.entries.has("rt.air_tech"):
		_seq = {"id": "rt.air_tech", "t0": T, "dur": 14.0 * DT, "wt": 0.6 if RenderAnim.reduced_motion else 1.0, "fit": true}


## The chase (cue `chase`, text start, blow or end; `n` the blow's number): the chaser follows his own send as drawn travel and beats the rival down in the air, up to six blows. The body shows it as the dive
## `rt.chase.dive` mixed over the travel from the start to the end; each blow is an ordinary beat (in the air, on the stance of the air).
func on_chase(text: String, k: int, n: int, T: float, tick: int = 0) -> void:
	# Encounter's agreed list (docs/director/pending/return/cues.md): `k` the blow's number (1 to 6) on `blow`; `n` is always an absolute tick: the contact tick on `blow` and `arrive`
	if text == "arrive":
		_chase_arrived_t = T
		chase_tick = n
		debug["chase_arrive"] = int(debug.get("chase_arrive", 0)) + 1
		return   # the state stays what it was (`start` or `blow`): the dive eases out in `_waiting_layer`
	chase_state = text
	chase_n = k if text == "blow" else (0 if text == "start" else chase_n)
	if text == "blow":
		chase_tick = n
	if text == "start":
		_chase_arrived_t = -1.0
		_chase_t = T
	debug["chase_" + text] = int(debug.get("chase_" + text, 0)) + 1


func on_miss(text: String, n: int, T: float) -> void:
	miss_cue = {"text": text, "n": n, "T": T}
	var id: String = "mi." + text
	if not AnimData.entries.has(id) or n <= 0:
		return
	_seq = {"id": id, "t0": T, "dur": float(maxi(n, 10)) * DT, "wt": 0.6 if RenderAnim.reduced_motion else 1.0, "fit": true}
	debug["misses"] = int(debug.get("misses", 0)) + 1


## The double hit (cue `double_hit`: both fighters throw a straight blow that lands on tick `n`): the blows are ordinary strike beats (`double` true), so the body needs nothing but the record for VFX and Camera.
func on_double_hit(n: int, bits: int, T: float) -> void:
	double_cue = {"n": n, "bits": bits, "T": T}
	debug["double_hits"] = int(debug.get("double_hits", 0)) + 1


## A point-blank bolt or blast (cues `energy_reach` and `energy_land`): kept for VFX (docs/vfx/reach.md); the blow itself is the key set the beat names (pk.* and rk.*).
func on_energy(kind: String, text: String, x: float, y: float, k: int, T: float) -> void:
	energy_cue = {"kind": kind, "text": text, "x": x, "y": y, "k": k, "T": T}
	debug[kind + "_" + text] = int(debug.get(kind + "_" + text, 0)) + 1


func on_stagger(text: String, n: int, T: float) -> void:
	if not RenderAnim.step3_cues or n <= 0:
		return
	var id: String = "s3.stagger_blocked" if (text == "perfect_block" or text == "zip") else ("s3.stagger_countered" if (text == "reversal" or text == "counter") else "")
	if id == "" or not AnimData.entries.has(id):
		return
	_seq = {"id": id, "t0": T, "dur": float(n) * DT, "wt": 1.0, "fit": true}
	_stun_watch = 0
	_stag_t0 = T
	debug["step3"] = int(debug.get("step3", 0)) + 1
	debug["staggers"] = int(debug.get("staggers", 0)) + 1


## The zip's cues are edges (zip.md sections 9 and 12): the read (DirZip.read) is what the body poses from. zip_light and zip_heavy start a zip: the plan the sim announced is kept for VFX and Camera
## (`zip_cue`), and the last end word is cleared. zip_out is the exit becoming known (6 or 10 ticks before the way out): the exit point and the ticks are kept (`zip_exit`).
func on_zip_cue(kind: String, amount: int, n_in: int, dur: float, rx: int, ry: int, T: float, path: String = "") -> void:
	flight_loop = path == "over" or path == "under"   # Encounter's flight strike names its path on the cue's text (zip, line, over, under, parting); a zip cue with none is today's
	_zip_end = {}
	_zblend = {}
	zip_cue = {"kind": "heavy" if kind == "zip_heavy" else "strike", "tell": amount, "in": n_in, "dur": dur, "reach_before": rx, "reach_after": ry, "T": T}


func on_zip_out(text: String, x: float, y: float, n: int, k: int, T: float) -> void:
	zip_exit = {"kind": text, "x": x, "y": y, "out": n, "reading": ["speed", "tech", "held"][clampi(k, 0, 2)], "T": T}


## A drop (SimFighter.drop: a zipper shot down on his way out): he falls for the ticks the sim says. The body is the tumble's (the ragdoll's flail from the pose he was in, the flight lead keeping a
## steep fall feet down, the brace before the ground) and the zip's layers are already gone (the read went empty on the same tick: the end word `down`).
func on_drop_start(T: float) -> void:
	_drop = {"t0": T, "landed": false}
	_zip = {}
	_zblend = {}
	debug["drops"] = int(debug.get("drops", 0)) + 1


## A skid that slows into a tumble sends no `land` event, so the brace never started and the flat skid pose was what rolled: the body reads the tumble's own count instead. The weight is the
## landed tumble's own, by the speed he has left and how worn he is; `tumble_end` and `journey_end` let it go as ever.
func _tumble_brace_read(f, T: float) -> void:
	var rolling: bool = f.state == "launched" and f.tumbleT >= 0 and f.slide > 0.0
	if rolling and not _tb_was and (_gc_hold_t0 < 0.0 or _gc_hold_t1 >= 0.0) and AnimData.pose_exists("gc.hold.brace_tumble"):
		var H: Dictionary = AnimData.ground.get("hold", {})
		var spd_k: float = lerpf(float(H.get("slow_k", 1.4)), float(H.get("fast_k", 0.7)), smoothstep(float(H.get("slow_speed", 300.0)), float(H.get("fast_speed", 1500.0)), float(f.slide)))
		var wear_k: float = 1.0 - float(H.get("worn_loosen", 0.5)) * smoothstep(float(H.get("worn_from", 0.5)), 1.0, maxf(_worn, _brinkp))
		_gc_hold_w = clampf(float(H.get("weight", 0.5)) * spd_k * wear_k, 0.0, float(H.get("max", 0.85))) * (0.6 if RenderAnim.reduced_motion else 1.0)
		_gc_hold_t0 = T
		_gc_hold_t1 = -1.0
		debug["tumble_brace"] = int(debug.get("tumble_brace", 0)) + 1
	_tb_was = rolling


## He reached the ground in his drop: nothing hurts. The soft catch of a tumble's landing at the data's weight (zip.json `dropped.land_w`), held until the drop ends; no slam, no crumple.
func on_drop_land(T: float) -> void:
	if _drop.is_empty():
		return
	_drop["landed"] = true
	var w: float = float(AnimData.zip.get("dropped", {}).get("land_w", 0.35))
	if RenderAnim.reduced_motion:
		w *= 0.6
	if AnimData.pose_exists("gc.hold.brace_tumble"):
		_gc_hold_t0 = T
		_gc_hold_t1 = -1.0
		_gc_hold_w = w


## The drop is over: `end` when the ticks ran out (the catch is let go, the stance takes over), or the sim's own word for a tech (a table in zip.json: `recover` plays the tech flip). A word with no entry plays as `end`.
func on_drop_end(kind: String, T: float) -> void:
	_drop = {}
	if _gc_hold_t0 >= 0.0 and _gc_hold_t1 < 0.0:
		_gc_hold_t1 = T
	var tech: Dictionary = AnimData.zip.get("dropped", {}).get("tech", {})
	var id: String = String(tech.get(kind, ""))
	if id != "" and AnimData.entries.has(id):
		_seq = {"id": id, "t0": T, "dur": float(AnimData.entries[id].dur) / 60.0, "wt": 1.0}
		debug["gc_poses"] = int(debug.get("gc_poses", 0)) + 1


## The riposte cue (the blocker's counter blow is coming): kept for VFX until the blow's own beat takes over; the posing is the beat's. `n` is the contact tick: a tick number after the
## cue's own, or the ticks ahead when it is smaller (the sim has not fixed which; see the report).
func on_riposte(text: String, n: int, tick_now: int) -> void:
	var ahead: int = n - tick_now if n > tick_now else n
	_rip_cue = {"kind": text if text == "heavy" else "light", "tick": tick_now, "ahead": maxi(ahead, 0)}


## A riposte's or a reversal's beat: the style and grade the data gives a riposte when the beat names none (a perfect timing: tech and perfect for a light, heavy for a heavy), and `_rip` marks it
## for the strike block (the wind-up cut to the data's 2 ticks or 3, no squash). Any other beat is returned as it is.
func _rip_args(args: Dictionary, cls: String) -> Dictionary:
	if not (bool(args.get("riposte", false)) or bool(args.get("reversal", false))):
		return args
	var R: Dictionary = AnimData.press.get("riposte", {})
	if R.is_empty():
		return args
	var a: Dictionary = args.duplicate()
	a["_rip"] = true
	if not a.has("style") and R.has("style"):
		a["style"] = String((R.style as Dictionary).get("heavy" if cls == "heavy" else "light", ""))
	if not a.has("grade") and R.has("grade"):
		a["grade"] = String(R.grade)
	return a


## How much of the block pose is left (1 to 0): it fades over the riposte's `fade` ticks ending on the blow's contact tick, and is gone after it. The riposte is read from the exchange's beats (this
## fighter's own blows that carry riposte or reversal); 1 when there is none.
func _rip_fade(S: SimState, f, T: float) -> float:
	var ex = S.dirS.ex
	if ex == null or (ex.A != f and ex.D != f):
		return 1.0
	var R: Dictionary = AnimData.press.get("riposte", {})
	if R.is_empty():
		return 1.0
	var role: String = "A" if ex.A == f else "D"
	var t0: float = T - ex.t
	var span: float = maxf(float(R.get("fade", 4)), 1.0) * DT
	var w: float = 1.0
	for b in ex.beats:
		if b.op == "strike" and String(b.args.a) == role and (bool(b.args.get("riposte", false)) or bool(b.args.get("reversal", false))):
			var tc: float = t0 + b.t
			w = minf(w, 1.0 - smoothstep(0.0, 1.0, (T - (tc - span)) / span))
	return w


## The other fighter of a step 3 cue (the one who staggers after a perfect block or a reversal, the one who absorbs a burst); a burst shoves him
## only if his own speed jumps in the next ticks (the sim decides the range), so that one waits for the shove.
func on_cue_other(kind: String, t_event: float) -> void:
	if not RenderAnim.step3_cues or not AnimData.cue_map.has(kind):
		return
	var m: Dictionary = AnimData.cue_map[kind]
	if m.has("other_if_stunned"):
		if t_event - _stag_t0 >= 0.0 and t_event - _stag_t0 < 0.5:
			return   # the stagger cue came first and has played it
		_stun_watch = 3
		_stun_seq = String(m.other_if_stunned)
		_stun_t0 = t_event
	elif m.has("other"):
		var sid: String = String(m.other)
		if AnimData.entries.has(sid):
			_seq = {"id": sid, "t0": t_event, "dur": float(AnimData.entries[sid].dur) / 60.0}
			debug["step3"] = int(debug.get("step3", 0)) + 1
	elif m.has("other_if_shoved"):
		_shove_watch = 4
		_shove_vx = _rd_vw.x if _rd_have else 0.0


## `front`: the blow came from the side the victim faces. amp 0 to 1 from the hit's strength.
## `d` is the way the blow pushes, in the body frame (x forward: a blow from the front pushes him toward -x); `force` the
## damage over 60 (0.15 to 1.6). The reaction is the pose (a flinch) plus the ragdoll's own motion along d: a head snap, a torso
## fold or arch, limbs thrown by the push, a step; scaled by the blow's force and by the victim's wear, with a deterministic
## variant per hit (a hash of the tick, the slot and the hit count: no random stream, so a replay shows the same).
func on_hit(T: float, region: String, front: bool, amp: float, kind: String = "", d: Vector2 = Vector2.ZERO, force: float = -1.0, tick: int = 0, hang: float = 0.0, duel: int = 0, stop: int = -1) -> void:
	if d == Vector2.ZERO:
		d = Vector2(-1.0 if front else 1.0, 0.0)
	if force < 0.0:
		force = amp * 70.0 / 60.0
	if armoured and kind != "guard" and amp < 0.8:
		force = (force if force >= 0.0 else amp * 70.0 / 60.0) * 0.3   # armour (a heavy winding or charging): a light does 0.3 of its worth to him, and shows it
		amp = maxf(0.2, amp * 0.5)
	_hit_n += 1
	if kind != "guard":
		_follow_kick(front, force)
	if RenderAnim.shiver_by_weight and stop == 0 and kind != "guard":
		# a blow that flows with no hit-stop (GD section 6: a mash freezes only its first) still shakes the struck body, small for a light, drawn only
		_shake_t0 = T
		_shake_k = 0.3 + 0.4 * clampf(amp, 0.2, 1.0)
	var h: int = _hash(tick, slot, _hit_n)
	var u: float = float(h & 1023) / 511.5 - 1.0
	var u2: float = float((h >> 10) & 1023) / 511.5 - 1.0
	var fmax: float = 1.6 + 0.2 * float(mini(duel, 8))   # a duel of perfects' amplified send: each level a fifth more, to level 8
	var vid: String = _pick_reaction(region, front, clampf(force, 0.15, fmax), d, h, kind)
	var wcl: String = _rv_weight(clampf(force, 0.15, fmax), AnimData.reactions) if not AnimData.reactions.is_empty() else "light"
	var life: float = 0.7   # a variant keeps its blow until its recovery has played
	if vid != "":
		for rec in AnimData.reactions.get("recover", []):
			if _rv_has(rec.weight, wcl):
				life = maxf(life, float(rec.start) + float(rec.dur))
	_reacts.append({"t0": T, "region": region, "front": front, "amp": clampf(amp, 0.2, 1.0), "kind": kind, "dx": d.x, "dy": d.y, "f": clampf(force, 0.15, fmax), "u": u, "hang": hang, "var": vid, "wc": wcl, "life": life})
	if _reacts.size() > 4:
		_reacts.pop_front()
	if not RenderAnim.layer("ragdoll"):
		return
	var ra: float = _rd_amp()
	var wear_k: float = 1.0 + 0.7 * _worn + 0.5 * _brinkp
	var F: float = clampf(force, 0.15, fmax) * wear_k * (1.0 + 0.25 * u) * ra
	if kind == "guard":
		F *= 0.4
	_rd.hit(d.x, d.y, F, int(AnimRagdoll.REGIONS.get(region, 1)), u, u2)
	_hit_free = minf(1.0, _hit_free + 0.5 * F + 0.3 * _worn)
	# the fighter's own shapes are the flinch keys: a light blow pulls in his brace shape, a heavy one his crumple shape
	var heavy_s: float = smoothstep(0.5, 1.1, force * wear_k)
	_hit_crum = heavy_s
	_hit_w = minf(1.0, _hit_w + 0.5 + 0.3 * heavy_s)
	_rd.out_w = 1.0


## A transformation took place (the sim's `transform` event). Its three beats (data/anim/forms.json) play over the pause's
## own ticks (full and short) or over sim time (live).
func on_transform(T: float, version: String) -> void:
	if AnimData.forms.has(version):
		_form = {"t0": T, "version": version}
		debug["variants"]["transform_" + version] = int(debug["variants"].get("transform_" + version, 0)) + 1


func socket(name: String) -> Vector3:
	if not _full_fk and not SOCKET_SET.has(name):
		AnimPose.fk(q, hips, gq, gp)
		_full_fk = true
	return gp[AnimRig.index[name]] + root_off


## The striking part of the blow being drawn, in model space: the fist, the foot, the knee, the elbow, the head (sockets.json limbs), past the joint by half its `end_len`. INF when no blow is drawn.
## Read only: VFX's star at the point of contact (blow_marks.gd).
func strike_point() -> Vector3:
	if _ci_dmg <= 0.0 or _ci_w <= 0.001:
		return Vector3.INF
	var kind: String = _ci_limb.get_slice("_", 0)
	var sk: Dictionary = AnimData.sockets.get("limbs", {}).get(kind, {})
	if sk.is_empty():
		return Vector3.INF
	var side: String = ""
	if _ci_limb.contains("_"):
		side = _ci_limb.right(1)
		if _ci_side:
			side = "l" if side == "r" else "r"
		side = "_" + side
	var bone: String = (kind if String(sk.get("mode", "ik")) == "ik" else String(sk["tip"])) + side
	if not AnimRig.index.has(bone):
		return Vector3.INF
	return socket(bone) + Vector3(float(sk.get("end_len", 6.0)) * 0.5, 0.0, 0.0)


## The head's centre in model space (for the head flashes).
func head_center() -> Vector3:
	var h: int = AnimRig.index["head"]
	return gp[h] + gq[h] * Vector3(0, 6, 0) + root_off


## The visual facing for this frame (computed once a frame, whichever pane asks first).
func update_face(S: SimState, f) -> float:
	var key: int = RenderAnim._frame_key(S)
	if key == _face_key:
		return vface
	_face_key = key
	if not _face_init:
		_face_init = true
		vface = f.face
		return vface
	var rf: float = _reel_face(S, f)
	if rf != 0.0:
		# a struck pack body is turned to the seat on the blow itself, with no turn to play: thrown back is back from the blow, whichever way it was flying
		if rf != vface:
			vface = rf
			debug["face_flips"] += 1
		_face_want_t = -1.0
		return vface
	var want: float = _wanted_face(S, f)
	if want == vface or want == 0.0:
		_face_want_t = -1.0
	elif _face_want_t < 0.0:
		_face_want_t = S.T
	elif S.T - _face_want_t >= FACE_HOLD or _hs_ex != null:   # (a horde blow lands in a few ticks: its turn does not wait)
		vface = want
		_face_want_t = -1.0
		_turn_t0 = S.T
		_turn_dir = want
		debug["face_flips"] += 1
	return vface


## Fighters in depth (docs/animation/fighters-in-depth.md; Game Design's depth.md): what the body reads from the sim's depth, all inert without it (`S.depthOn` false: every field 0, nothing posed).
## The pair's line turns him: `depth_yaw` is the angle (eased over 0.12 s, at most 0.6 rad, fading as the two part along the street) from his front to the rival, so a fight at 20 degrees to the street shows as two
## bodies turned toward each other and not as a slide. His own speed in depth is read from his depth tick to tick, so a step in depth needs no cue.
func _depth_read(S: SimState, f, dt: float) -> void:
	if not S.depthOn:
		if depth_on:
			depth_on = false
			depth_yaw = 0.0
			depth_line = 0.0
			depth_vz = 0.0
		_dz_prev = f.z
		_dz_tick = S.tick
		return
	depth_on = true
	var o = _opponent(S, f)
	var dz: float = (o.z - f.z) if o != null else 0.0
	var dx: float = absf(SimWrap.sdx(f.x, o.x)) if o != null else 1.0e9
	var ang: float = atan2(dz, maxf(dx, 1.0)) * (1.0 - smoothstep(300.0, 700.0, dx))
	ang = clampf(ang, -0.6, 0.6)
	if f.state == "launched" or f.state == "dropped" or f.state == "down":
		ang = 0.0   # a body in the air or on the ground turns by the sim's own rotation, not by the line
	depth_line = rad_to_deg(ang)
	var k: float = 1.0 if dt <= 0.0 else 1.0 - exp(-dt / 0.12)
	depth_yaw = lerpf(depth_yaw, ang, k)   # positive: the front turned toward the camera (z is positive toward it)
	var n: int = maxi(1, S.tick - _dz_tick) if _dz_tick >= 0 else 1
	depth_vz = (f.z - _dz_prev) / float(n)
	_dz_prev = f.z
	_dz_tick = S.tick


## A step in depth (the sidestep's 1 bh in 15 ticks, a brawl's drift, a slide along a face): the feet alternate as he goes, so it reads as a step and not a slide. Two poses (wave depth1: the near foot lifts and
## crosses, then the far foot catches up), mixed by the footfall phase of the distance he has moved (a footfall every 36 units); the stepping side follows the direction (the mirrored pair for the other way).
## Only on the ground, and only when he is free: a blow, a cue or a reaction draws over it.
func _depth_step_layer(S: SimState, f) -> void:
	if not depth_on or f.state != "free" or absf(f.y - WorldWater.floorAt(S, f.x, f.z)) > 8.0:
		return
	var v: float = absf(depth_vz)
	if v < 0.25:
		return
	_stride += v / 36.0
	var amp: float = smoothstep(0.6, 2.0, v) * 0.85
	if amp <= 0.001 or not AnimData.pose_exists("dp.cross_a.step"):
		return
	var ph: float = fposmod(_stride * 0.5, 1.0)
	var mir: bool = (depth_vz < 0.0) != (vface < 0.0)   # toward the camera or away, in his own model space (he is turned by his face)
	if ph < 0.5:
		_mix_pose(AnimData.pose("dp.cross_a.step", mir), sin(PI * ph * 2.0) * amp)
	else:
		_mix_pose(AnimData.pose("dp.cross_b.step", mir), sin(PI * (ph - 0.5) * 2.0) * amp)


## His rival: the one in his exchange, else the nearest (shortest arc, and depth when it is on). With two bodies it is the other one, as it always was; with more (a guard beside the Empress, one versus many) a body that
## is in the fight and not the partner looks at, and is looked at by, the nearest.
func _opponent(S: SimState, f):
	# the hold's partner when the sim gives one (a view field it will carry, `holdPartner`): in a clinch the right other body is not always the nearest
	var hp = f.get("holdPartner")
	if hp != null and S.fighters.has(hp) and hp != f:
		return hp
	var ex = S.dirS.ex
	if ex != null:
		if ex.A == f and ex.D != null:
			return ex.D
		if ex.D == f and ex.A != null:
			return ex.A
	var best = null
	var best_d: float = 1.0e18
	for o in S.fighters:
		if o == f or (S.fallOn and o.out):
			continue   # fall flight: a free flight slot is parked straight over the spot it landed on, so by the distance along the ground it would often be the nearest
		var dx: float = SimWrap.sdx(f.x, o.x)
		var dz: float = (o.z - f.z) if S.depthOn else 0.0
		var d: float = dx * dx + dz * dz
		if d < best_d:
			best_d = d
			best = o
	return best


## A body that is in the fight and not the partner (a guard waiting his turn, the Empress's other guard: one versus many, Encounter's model): free, with an exchange running that is not his. He does not stand in his
## idle: ninety ticks (1.5 s) make one round, so he interjects at most once in that time: he circles (a shuffle of small steps), raises his guard, takes one step in, and settles; and a blow that lands on the partner's
## rival within 400 units makes him flinch. From poses that exist (stance, move, react); the weights are the whole of it. Nothing with two bodies: `waiting_kind` stays "".
func _waiting_layer(S: SimState, f) -> void:
	waiting_kind = ""
	# the chase: the chaser is dived toward the rival from the start cue to the end cue (two bodies or many)
	if chase_state == "start" or chase_state == "blow":
		var cw: float = smoothstep(0.0, 4.0 * DT, S.T - _chase_t) if chase_state == "start" else 1.0
		if _chase_arrived_t >= 0.0:
			cw *= 1.0 - 0.75 * smoothstep(0.0, 4.0 * DT, S.T - _chase_arrived_t)   # arrived: the blows' own beats draw the body, the dive keeps a quarter
		if AnimData.pose_exists("rt.chase.dive") and f.state == "free":
			_mix_pose(AnimData.pose("rt.chase.dive", vface < 0.0), 0.55 * cw)
	elif chase_state == "end":
		chase_state = ""
	if not interject.is_empty():
		var tl: float = S.T
		var land: float = float(interject.land)
		var dur: float = float(interject.dur)
		if tl > land + 4.0 * DT:
			interject = {}
		elif AnimData.pose_exists("rt.interject.tell") and f.state == "free":
			var iw: float = smoothstep(land - dur, land - dur * 0.55, tl) * (1.0 - smoothstep(land, land + 4.0 * DT, tl))
			_mix_pose(AnimData.pose("stance.aggressive"), 0.4 * iw)
			_mix_pose(AnimData.pose("rt.interject.tell", vface < 0.0), 0.85 * iw)
			waiting_kind = "interject"
			return
	if S.fighters.size() <= 2 or f.state != "free":
		return
	var ex = S.dirS.ex
	if ex == null or ex.A == f or ex.D == f:
		return
	var ph: int = (S.tick + slot * 23) % 90
	var kind: String = "circle"
	var w_g: float = 0.35   # the guard's baseline: a little raised
	if ph >= 45 and ph < 61:
		kind = "guard"
		w_g = lerpf(0.35, 0.75, smoothstep(45.0, 50.0, float(ph)) * (1.0 - smoothstep(56.0, 61.0, float(ph))))
	elif ph >= 61 and ph < 73:
		kind = "step_in"
	elif ph >= 73:
		kind = "settle"
		w_g = lerpf(0.5, 0.35, smoothstep(73.0, 89.0, float(ph)))
	var sd: AnimPose = AnimData.pose("stance.defensive")
	_mix_pose(sd, w_g)
	var vface_s: bool = vface < 0.0
	match kind:
		"circle":
			var half: int = (ph / 22) % 2
			var tt: float = float(ph % 22) / 22.0
			_mix_pose(AnimData.pose("move.step_f" if half == 0 else "move.step_b", vface_s), 0.3 * sin(PI * tt))
		"step_in":
			var tt2: float = float(ph - 61) / 12.0
			_mix_pose(AnimData.pose("move.step_f", vface_s), 0.55 * sin(PI * tt2))
			_mix_pose(AnimData.pose("stance.aggressive"), 0.35 * sin(PI * tt2))
	# a blow lands on one of the two in the exchange close by: a flinch for the length of his reaction, by distance
	for rv in [ex.A, ex.D]:
		if rv == null or rv == f:
			continue
		var rf: AnimFighter = RenderAnim.fighter(S, rv)
		if not rf._reacts.is_empty():
			var near: float = 1.0 - smoothstep(150.0, 400.0, absf(SimWrap.sdx(f.x, rv.x)))
			if near > 0.01:
				kind = "flinch"
				_mix_pose(AnimData.pose("react.flinch_b", vface_s), 0.5 * near)
	waiting_kind = kind


## The side a reeling pack body faces: its seat's (0 for any other body, or with the horde poses off).
func _reel_face(S: SimState, f) -> float:
	if not _jg.is_empty() and float(_jg.face) != 0.0:
		return float(_jg.face)
	if not RenderAnim.horde_poses or not S.hordeOn or f.hd == null or f.hd.kind == 0 or f.hd.phase != 5:
		return 0.0
	if f.state == "dropped" and absf(f.vx) < 1.0:
		return vface   # knocked off its feet and lying where it landed: it doesn't turn over to follow a seat that passes it
	var me: int = S.fighters.find(f)
	if me < 0 or me >= S.horde.mark.size():
		return 0.0
	var dx: float = SimWrap.sdx(f.x, S.fighters[int(S.horde.mark[me])].x)
	return signf(dx) if absf(dx) > FACE_DEAD else 0.0


func _wanted_face(S: SimState, f) -> float:
	var tgf: float = _target_face(S, f)
	if tgf != 2.0:
		return tgf   # the kept target's say (a seat faces its target, or keeps its face with nobody; a squared-up pack body faces its seat)
	var opp = _opponent(S, f)
	if _hs_ex != null:
		opp = _hs_ex.D   # a seat with a blow on its way in a horde match faces its mark (the sim turns it only as the blow lands)
	var dx: float = SimWrap.sdx(f.x, opp.x) if opp != null else 0.0
	var ex = S.dirS.ex
	var engaged: bool = (ex != null and (ex.A == f or ex.D == f)) or f.state == "locked" or f.beamCharge != null or _hs_ex != null
	if not engaged and _ar_t0 > -5.0 and RenderAnim.air_recover and f.state == "free" and absf(dx) > FACE_DEAD:
		# the air regained: he faces the foe the whole recovery (never the way he is still drifting); a turn waits until the lean has unwound (a mirror of a leaning body is a pop), then it is one clean turn
		return vface if absf(_lead_d) > 0.15 else signf(dx)
	if engaged:
		return signf(dx) if absf(dx) > FACE_DEAD else 0.0
	if f.state == "free" and absf(f.vx) > TRAVEL_FACE:
		var travel: float = signf(f.vx)
		# backing away from a close opponent keeps the face on him (the retreat pose); any other run faces the way it goes
		if travel != signf(dx) or absf(dx) > NEAR_LOOK or int(f.stance) == 3:
			return travel
		return signf(dx)
	if f.state == "free" and opp != null and absf(dx) > FACE_DEAD and absf(dx) < NEAR_LOOK and int(f.stance) != 3:
		return signf(dx)
	return f.face


static func _hash(a: int, b: int, c: int) -> int:
	var h: int = (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return (h ^ (h >> 16)) & 0xFFFFFFFF


static func _ease_out_back(u: float, ov: float) -> float:
	return 1.0 - (1.0 - u) * (1.0 - u) + ov * sin(PI * u) * u


func _mixh(dst_h: Vector3, src_h: Vector3, w: float) -> Vector3:
	return dst_h.lerp(src_h, w)


# ------------------------------------------------------------------ the solve

func solve(S: SimState, f, prof: Dictionary) -> void:
	_prof = prof
	# On twos: a snappy fighter with nothing happening (no exchange, cue, reaction or beam) solves every second tick and the
	# bone writes are skipped on the others. A blow always solves, so no contact frame is missed.
	if version > 0 and float(prof.get("solve_hz", 60.0)) < 59.0 and (S.tick & 1) == 1 and _jg.is_empty() and _won.is_empty() and _fin_on == "" and not _fin_drawn and _idle(S, f):   # (a juggled body spins under its pose: solved every tick)
		frame = RenderAnim._frame_key(S)
		return
	version += 1
	update_face(S, f)
	_wound_read(f)
	var T: float = S.T
	var dt: float = clampf(T - _last_T, 0.0, 0.1) if _last_T >= 0.0 else 0.0
	_depth_read(S, f, dt)
	var first: bool = _last_T < 0.0
	_last_T = T
	_set_lag(float(prof.get("lag", 0.3)))
	# 1. the base pose: what the fighter is doing when no blow, cue or reaction is on (a launch or a power-up moves on the
	# fluid profile, the rest on the default)
	_target_base(S, f, T)
	var bprof: Dictionary = _part_prof("launch") if f.state == "launched" else (_part_prof("power") if f.state == "charging" else prof)
	var k: float = 1.0 if first else 1.0 - exp(-dt / maxf(float(bprof.get("base_tau", 0.08)), 0.001))
	if _settle <= 40 or first:
		if RenderAnim.layer("transitions") and not first and _base_lagged():
			# the arms and hands follow the torso a little later (a guard comes up with overlap, not as one block)
			var e0: float = 1.0 - k
			for i in range(AnimRig.N):
				var kt: float = 1.0 - pow(e0, _base_r[i])
				_base[i] = AnimJoints.slerp_limb(_base[i], _tq[i], kt) if (AnimJoints.ik_limits and AnimJoints.is_limb[i] == 1) else _base[i].slerp(_tq[i], kt)
		else:
			AnimPose.mix(_base, _tq, k)
		_base_hips = _base_hips.lerp(_tq_hips, k)
		_base_curl = _base_curl.lerp(_tq_curl, k)
	elif _settle == 41:
		for i in range(AnimRig.N):
			_base[i] = _tq[i]
		_base_hips = _tq_hips
		_base_curl = _tq_curl
	for i in range(AnimRig.N):
		q[i] = _base[i]
	hips = _base_hips
	curl = _base_curl
	_depth_step_layer(S, f)
	_waiting_layer(S, f)
	# 2. a cue pose from Combat's cue events
	if not _cue.is_empty():
		var t: float = T - float(_cue.t0)
		var d: float = float(_cue.dur)
		if t >= d:
			_cue = {}
		elif t >= 0.0:
			var w: float = smoothstep(0.0, RenderLook.CUE_IN, t) * (1.0 - smoothstep(d - RenderLook.CUE_OUT, d, t))
			var cp: AnimPose = AnimData.pose(String(AnimData.cue_poses[_cue.kind]))
			AnimPose.mix(q, cp.q, w * 0.9)
			hips = hips.lerp(cp.hips, w * 0.9)
			curl = curl.lerp(cp.curl, w * 0.9)
	if not _seq.is_empty():
		if T >= float(_seq.t0) + float(_seq.dur) + 0.05:
			_seq = _seq_next
			_seq_next = {}
		else:
			var sq_w: float = float(_seq.get("wt", 1.0))
			var sq_id: String = String(_seq.id)
			if sq_id.begins_with("s3.perfect_block") or sq_id.begins_with("s3.reversal"):
				sq_w *= _rip_fade(S, f, T)   # the block pose gives way to the riposte that leaves from it
			_entry_layer(float(_seq.t0), float(_seq.dur), sq_id, T, 1.0 / float(_prof.get("solve_hz", 60.0)), sq_w, bool(_seq.get("fit", false)))
	_ia_snap = false
	# (a first arrival that waits for the other is in state "waiting": one in the air keeps its arrival there, and its air idle)
	if (f.state == "intro" or (f.state == "waiting" and RenderAnim.air_arrival and bool(_intro.get("air", false)))) and RenderAnim.intro_poses and not AnimData.intro.is_empty():
		if _intro.is_empty():
			# the first frame, before any event has been drained (the sim sets the state at the start, the events come with the first tick): he is already falling
			_intro = {"on": true, "fall_t": -1.0, "fall_dur": 0.6, "land_t": -1.0, "stare_t": -1.0, "stare_dur": 2.6}
		_intro_layer(S, f)
	if _ls_t0 >= 0.0 and AnimData.pose_exists("ls.hold.resolve") and f.state == "free":
		var LS: Dictionary = AnimData.last_stand
		var lw: float = smoothstep(0.0, float(LS.get("in", 0.6)), T - _ls_t0)
		if _ls_t1 >= 0.0:
			lw *= 1.0 - smoothstep(0.0, float(LS.get("out", 0.5)), T - _ls_t1)
			if T - _ls_t1 >= float(LS.get("out", 0.5)):
				_ls_t0 = -1.0
				_ls_t1 = -1.0
		lw *= float(LS.get("hold_weight", 0.3)) * (0.6 if RenderAnim.reduced_motion else 1.0)
		if lw > 0.001:
			var rp: AnimPose = AnimData.pose("ls.hold.resolve")
			AnimPose.mix(q, rp.q, lw)
			hips = hips.lerp(rp.hips, lw)
			curl = curl.lerp(rp.curl, lw)
	_agency_layer(S, f, T)
	_target_layer(S, f, T)
	_horde_layer(S, f, T)
	_energy_layer(S, f, T)
	if not _gest.is_empty():
		_gesture_layer(S, f, T)
	if RenderAnim.tumble_brace:
		_tumble_brace_read(f, T)
	if _gc_hold_t0 >= 0.0 and AnimData.pose_exists("gc.hold.brace_tumble"):
		var hin: float = float(AnimData.ground.get("hold", {}).get("in", 0.08))
		var hout: float = float(AnimData.ground.get("hold", {}).get("out", 0.15))
		var hw: float = smoothstep(0.0, hin, T - _gc_hold_t0)
		if _gc_hold_t1 >= 0.0:
			hw *= 1.0 - smoothstep(0.0, hout, T - _gc_hold_t1)
			if T - _gc_hold_t1 >= hout:
				_gc_hold_t0 = -1.0
				_gc_hold_t1 = -1.0
		if hw > 0.001:
			var bt: AnimPose = AnimData.pose("gc.hold.brace_tumble")
			AnimPose.mix(q, bt.q, hw * _gc_hold_w)
			hips = hips.lerp(bt.hips, hw * _gc_hold_w)
			curl = curl.lerp(bt.curl, hw * _gc_hold_w)
	if _skim_t0 >= 0.0:
		var sk_t: float = T - _skim_t0
		if sk_t > 0.35:
			_skim_t0 = -1.0
		elif sk_t >= 0.0:
			_mix_pose(AnimData.pose("skip.water"), smoothstep(0.0, 0.04, sk_t) * (1.0 - smoothstep(0.12, 0.35, sk_t)) * 0.85)
	# 3. the exchange: approach and strike parts
	_part = ""
	_skip_inertia = _ia_snap
	_blow_snap = false
	_ci_w = 0.0
	_ci_wb = 0.0
	_fin_blow = false
	_ci_out = false
	_ci_landed = false
	_ci_back = false
	_ci_at_spark = false
	_rushing = false
	_contact_now = false
	_tc_left = -1.0
	_pr_dx = 0.0
	_pr_carry = 0.0
	press = {}
	riposte = {}
	AnimZip.layers(self, S, f, T, dt)
	var ex = S.dirS.ex
	var hx = _horde_strike(S, f, T)   # a seat's blow in a horde match: no exchange in the sim, so a record of its own (null otherwise)
	if ex != null and (ex.A == f or ex.D == f):
		_exchange_layers(S, f, ex, T)
		_stick_hold_layer(S, f, dt)
	elif hx != null:
		_exchange_layers(S, f, hx, T)
		_sh_w = 0.0
	else:
		_sh_w = 0.0
		if not _rl.is_empty():
			_landed_layer(S, f, T)
	if riposte.is_empty() and not _rip_cue.is_empty():
		# the riposte cue has come and the blow's own beat is not in the exchange yet: VFX is told what is coming
		var rip_left: int = int(_rip_cue.ahead) - (S.tick - int(_rip_cue.tick))
		if rip_left >= -12:
			riposte = {"kind": String(_rip_cue.kind), "reversal": false, "sure": false, "ticks_to_contact": rip_left, "cue": true}
		else:
			_rip_cue = {}
	# 4. the signature beam, and a transformation
	_beam_layer(S, f, T)
	_struggle_layer(S, f, dt)
	if not _form.is_empty():
		_transform_layer(S, T)
	# 4a. the head looks at the opponent
	if RenderAnim.layer("look"):
		_look_at(S, f, dt)
	# 4a2. the aimed finisher's follow-through, over the strike that has just landed
	debug.erase("fin")
	_fin_drawn = _fin_on != ""
	if _fin_drawn and not _fin_stop:   # (in the stop the strike's own hit frame stands: _finish_still)
		_finish_layer()
	# 4b. a broken arm hangs, a broken leg is favoured
	if _arm_broken or _leg_broken:
		_wound_limbs(f, T)
	# 5. reactions to blows
	_recoil_x = 0.0
	_recoil_y = 0.0
	_step_x = 0.0
	_reaction_layer(T)
	# 5a. feet on the slope under him, a skid pitched to the ground (before the contact solve, so a blow reaches from the new stance)
	if RenderAnim.layer("feet"):
		var tf: int = Time.get_ticks_usec() if RenderAnim.debug_checks else 0
		_ground_feet(S, f, dt)
		if RenderAnim.debug_checks:
			debug["feet_usec"] += Time.get_ticks_usec() - tf
			debug["feet_n"] += 1
	if RenderAnim.joint_audit:
		audit = {"A": AnimJoints.violations(q, _rd.shape_key)}
	if RenderAnim.rush_brace and _rb_end > 0.0 and not (_fin_drawn and not _fin_stop):   # (a lunge's brace kept the legs for five ticks over the finish's follow-through)
		_brace_layer(_rb_end, _rb_dur, T, S.tick)
	elif not brace.is_empty() and bool(brace.on):
		brace.on = false
		brace.w = 0.0
	# 5b. the striking limb reaches the defender (the contact solve)
	if (_ci_w > 0.001 or _ci_wb > 0.001) and not _fin_blow:   # (the finisher's arm stays straight out as drawn; the held body is brought to it, _finish_meet)
		_contact_ik(S, f)
	else:
		_ci_stl_tc = [-1.0, -1.0]   # no contact solve in force: the next blow's set-back is its own (a latch is for one blow)
	if RenderAnim.joint_audit:
		audit["B"] = AnimJoints.violations(q, _rd.shape_key)
	# 5c. the active ragdoll: the body's own motion on top of the pose (the pose is in charge while a blow is thrown)
	if _rd.out_w > 0.001:
		_rd.apply(q, _rd.out_w * (0.3 if (_part != "" or _ci_w > 0.001 or _hd_snap) else 1.0), _rd_scale())   # (a horde tell or swing is in charge too: the raised fists were let down by the passive ragdoll)
	if RenderAnim.joint_audit:
		audit["C"] = AnimJoints.violations(q, _rd.shape_key)
	# 5d00. flight overhaul (unit G): the burst and the brake poses, the bank, the shudder of a nearby impact
	if RenderAnim.layer("flight") and not _hd_snap:   # (a horde tell or swing is the pose in full: the burst and brake poses swept the raised fists back down)
		_flight_layers(T, f)
	# 5d01. the winner in the wreckage (unit K)
	if RenderAnim.layer("personality"):
		_win_layer(S, f, T)
	# 5d0. idles and transitions with personality (overhaul unit F): the weight shift, the knee bounce and the breath of the stance and
	# the form, and a turn-around as a step
	if RenderAnim.layer("personality") and (f.state == "free" or f.state == "locked") and _part == "" and _ci_w < 0.001:
		var calm: float = 1.0 - clampf(absf(f.vx) / 300.0, 0.0, 1.0)
		if f.state == "free" and calm > 0.05:
			_personality_layer(T, int(f.stance), clampi(int(f.tier) - 1, 0, 3), calm)
		_turn_layer(T)
	# 5d. polish: lean into acceleration (free flight and movement), the hover bob
	if RenderAnim.layer("lean"):
		if absf(_lean) > 0.002:
			q[AnimRig.index["pelvis"]] = q[AnimRig.index["pelvis"]] * Quaternion(Vector3(0, 0, 1), -_lean * 0.6)
			q[AnimRig.index["spine_2"]] = q[AnimRig.index["spine_2"]] * Quaternion(Vector3(0, 0, 1), -_lean * 0.4)
		if _air_w > 0.3:
			hips.y += sin(T * TAU * 0.7 + slot * 1.3) * 1.4 * _air_w * _rd_amp()
			q[AnimRig.index["spine_2"]] = q[AnimRig.index["spine_2"]] * Quaternion(Vector3(0, 0, 1), sin(T * TAU * 0.5 + slot) * 0.03 * _air_w * _rd_amp())
	# 6. moving hold, hit-stop shiver, spring chains
	var drift: float = float(prof.get("hold_drift", 0.0))
	if drift > 0.0:
		q[AnimRig.index["spine_2"]] = q[AnimRig.index["spine_2"]] * Quaternion(Vector3(0, 0, 1), sin(T * 2.3 + slot * 1.7) * 0.014 * drift)
		q[AnimRig.index["head"]] = q[AnimRig.index["head"]] * Quaternion(Vector3(0, 0, 1), sin(T * 1.7 + slot) * 0.02 * drift)
	if _worn > 0.04 or _brinkp > 0.4:
		_wear_motion(f, T)
	var shiver: float = float(prof.get("shiver", 0.0))
	if SimClock.left(S) > 0.0:
		_stop_pk = maxf(_stop_pk, SimClock.left(S))
	else:
		_stop_pk = 0.0
	var shv := Vector3.ZERO
	if SimClock.left(S) > 0.0 and shiver > 0.0:
		# the shake follows the stop's weight: a mashed light's 2 ticks a little over half the profile's, 8 ticks as before, a launch's 12 a fifth more, a decisive blow's 20 and the KO's 24 at most 1.6
		var wk: float = clampf(sqrt(_stop_pk * 60.0 / 8.0), 0.5, 1.6) if RenderAnim.shiver_by_weight else 1.0
		shv = Vector3(_signed(S.tick, slot), _signed(S.tick + 13, slot) * 0.6, 0.0) * shiver * wk
	elif RenderAnim.shiver_by_weight and shiver > 0.0 and S.T - _shake_t0 < SHAKE_S:
		var sk: float = _shake_k * (1.0 - (S.T - _shake_t0) / SHAKE_S)
		shv = Vector3(_signed(S.tick, slot), _signed(S.tick + 13, slot) * 0.6, 0.0) * shiver * sk
	root_off = shv   # the root's own offset starts again from nothing each frame, as it did
	if RenderAnim.debug_checks:
		debug["shiver"] = shv.length()
	root_off.x += _recoil_x + _step_x + _pr_dx + _pr_carry
	root_off.y += _zip_dy
	if _lean_t0 > -5.0 or _over_t0 > -5.0 or _block_t0 > -5.0:
		root_off.x += _evade_offsets(T)
	root_off.y += _recoil_y
	if _smear != 0.0:
		root_off.x += _smear_now(T)
		if T - _smear_t0 >= 0.05:
			_smear = 0.0
	_springs(f)
	_follow_apply()
	# 6a. inertialisation: a join in the solved pose decays instead of popping
	_inertialise(dt, prof)
	if RenderAnim.debug_checks:
		layers = ("cue:" + String(_cue.get("kind", "")) + " " if not _cue.is_empty() else "") + ("rush " if _rushing else "") + ("react " if not _reacts.is_empty() else "") + ("ik " if _ci_w > 0.001 else "") + ("beam " if f.beamCharge != null else "") + (f.state + " ")
	_hold_feed(S, f, T)
	_grip_layer(S, f, dt)
	_ack_layer(S, f, dt)
	_pre_layer(S, f, dt)
	_snap_layer(S, f, dt)
	_plant_layer(S, f)
	_loco_layer(S, f, dt)
	_pile_charge_layer(S, f)
	_tap_raise_layer(S, f)
	_ground_layer(S, f, dt)
	_pop_layer(S, f, dt)
	_air_recover_layer(S, f, dt)
	_air_brake_layer(S, f, dt)
	_recoil_layer(S, f, dt)
	_lead_layer(S, f, dt)
	if not zip.is_empty() or absf(_zip_tilt) > 0.002 or _zip_depth != 0.0 or (f.rush != null and float(f.rush.arc) != 0.0):
		AnimZip.orient(self, S, f, dt)
	_free_arm_slew(dt, String(f.state))
	if _hd_limp > 0.001:
		# out cold (a felled pack body, a downed seat): every later layer of the ground (the skid and tumble, the planted feet, the lean, the recovery in the air) is written for a body that is still fighting and sat it up as it
		# slid (seen on a shore: the head back up to 53 units of 68 standing). So the limp pose is laid on again after all of them, and their offset of the root goes with it
		_mix_pose(_hd_limp_pose, _hd_limp)
		root_off *= 1.0 - _hd_limp
		# the view spins a launched body about its middle by the sim's rot, which goes on rolling while it slides: a flat pose spun there goes head first into the ground, legs up. In the air that tumble is right; on the ground
		# it is taken back out of the pose (the same turn the other way about the same point, mirrored with the facing), eased in over a tenth of a second
		var low: bool = f.slide > 0.0 or f.y - SimFighter.floorFor(S, f, f.x, 0.0) <= 10.0 or (_ro_on and f.state == "launched")   # (rolling over: its hops are not spun in the screen's plane either)
		var turn: float = 0.0   # how much of the view's turn the pose takes back (radians)
		if _jg.is_empty():
			_hd_flat = move_toward(_hd_flat, 1.0 if low else 0.0, dt * 10.0)
			turn = wrapf(float(f.rot), -PI, PI) * _hd_flat
		else:
			turn = _juggle_turn(S, f, low, dt)
		var phi: float = turn * (-1.0 if vface < 0.0 else 1.0) * _hd_limp
		if absf(phi) > 0.001:
			var back := Quaternion(Vector3(0, 0, 1), phi)
			var arm: Vector3 = Vector3(0.0, FighterView.PIVOT_Y, 0.0) - (AnimRig.rest_local[1] + hips)   # from the pelvis to the view's turning point
			q[1] = back * q[1]   # turned at the pelvis (the hip offset is read the same by the sockets and the skeleton there), the rest of the turn in the root's offset
			root_off = back * root_off + arm - back * arm
	else:
		_hd_flat = 0.0
	_wall_layer(S, f)
	_slide_layer(S, f, dt)
	_breath_layer(S, f)
	_roll_layer(S, f)
	_finish_still(shv)
	_finish_meet(S, f)
	_tow_layer(S, f, dt)
	# 6b. the limb pass: elbows and knees stay hinges in human range, arms stay out of the shoulder's blind spot
	if RenderAnim.joint_audit:
		audit["D"] = AnimJoints.violations(q, _rd.shape_key)
	debug["limit_fix"] = AnimPose.limit_limbs(q, _rd.shape_key)
	# 7. sockets: only the chains the views read (the head and the near hand); the rest is on demand
	AnimPose.fk_chain(q, hips, gq, gp, SOCKET_CHAIN)
	_full_fk = false
	if RenderAnim.press_styles:
		_press_record(T, f, S.tick)
	if is_nan(q[0].x) or is_nan(q[5].w):
		debug["nan"] += 1
		q[0] = Quaternion.IDENTITY
	elif RenderAnim.debug_checks:
		for i in range(AnimRig.N):
			if is_nan(q[i].x) or is_nan(q[i].w):
				debug["nan"] += 1
				q[i] = Quaternion.IDENTITY
	frame = RenderAnim._frame_key(S)


## Nothing is asking for a precise pose this tick.
func _idle(S: SimState, f) -> bool:
	var ex = S.dirS.ex
	return _hs_ex == null and (ex == null or (ex.A != f and ex.D != f)) and _cue.is_empty() and _seq.is_empty() and _shove_watch == 0 and _stun_watch == 0 and _reacts.is_empty() and f.beamCharge == null and S.beams.is_empty() and SimClock.left(S) <= 0.0 and _form.is_empty() and _rd.out_w <= 0.001 and (_cp.is_empty() or DirBrawl.inPlace(f))   # (a charge giving way is drawn every tick: two ticks is all a cut has)


## A blow counts as heavy from the exchange kind, the strike's own weight (o.big) or its damage.
static func _is_heavy(ex, args: Dictionary) -> bool:
	var o = args.get("o")
	return ex.kind == "heavy" or (o != null and bool(o.get("big", false))) or float(args.get("dmg", 0.0)) >= 40.0


static func _signed(tick: int, s: int) -> float:
	return float(_hash(tick, s, 7) & 1023) / 511.5 - 1.0


var _tq_hips := Vector3.ZERO
var _tq_curl := Vector2(0.5, 0.5)


func _target_base(S: SimState, f, T: float) -> void:
	var stance: int = clampi(int(f.stance), 0, 3)
	var vf: float = f.vx * vface
	var state: String = f.state
	# The blend weights, quantised to sixteenths: while they and the stance do not change the target is not rebuilt (the
	# base smoothing hides the steps), and once it has settled the smoothing stops too.
	var w1: float = 0.0
	var w2: float = 0.0
	var w3: float = 0.0
	var w4: float = 0.0              # hovering
	var w5: float = 0.0              # climbing
	var w6: float = 0.0              # diving
	var w7: float = 0.0              # winded (1) or relaxed (0.5) idle
	var w8: float = 0.0              # sprint, on top of the dash
	var w9: float = 0.0              # a guarded step forward
	var w10: float = 0.0             # a guarded step back
	var w11: float = 0.0             # the stance sagging toward the brink
	var w12: float = 0.0             # skidding on the back (moving away from the way he faces)
	var w13: float = 0.0             # skidding face down
	var w15: float = 0.0             # the push-up stage of a get-up
	var w16: int = 0                 # the winner's beat (1 stand, 2 survey, 3 the end)
	var w17: float = 0.0             # a KO's fall, 0 to 1 over the first half second down
	var w14: float = 0.0             # the rise out of the crouch after it (slower when worn)
	if state == "down":
		_was_down = true
	elif _was_down:
		_was_down = false
		_rise_t0 = T
		_rise_dur = 0.25 + 0.55 * maxf(_worn, _brinkp)
		if RenderAnim.ground_poses and RenderAnim.layer("transitions") and AnimData.entries.has("gc.getup_quick") and _seq.is_empty():
			var slow: bool = maxf(_worn, _brinkp) > float(AnimData.ground.get("getup", {}).get("slow_above", 0.45))
			_seq = {"id": "gc.getup_slow" if slow else "gc.getup_quick", "t0": T, "dur": _rise_dur, "wt": 1.0, "getup": true}
			_rise_t0 = -1.0   # the sequence is the rise; the blend toward down.getup would double it
	if _rise_t0 >= 0.0 and RenderAnim.layer("transitions"):
		var rt: float = T - _rise_t0
		if rt >= _rise_dur:
			_rise_t0 = -1.0
		elif state == "free":
			w14 = 1.0 - smoothstep(0.0, _rise_dur, rt)
	_air_w = 0.0
	var mode: int = 0
	if f.slide > 0.0:
		mode = 1
		var sk: float = smoothstep(250.0, 600.0, absf(f.vx))
		if vf < 0.0:
			w12 = sk
		else:
			w13 = sk
	elif state == "launched" or state == "dropped":
		var speed: float = Vector2(f.vx, f.vy).length()
		w1 = smoothstep(700.0, 2200.0, speed)
		w2 = (1.0 - smoothstep(150.0, 600.0, speed)) * 0.7
		mode = 2
	elif state == "down":
		if RenderAnim.ragdoll_enabled:
			w1 = smoothstep(0.5, 0.72, f.stateT)
			w15 = smoothstep(0.28, 0.5, f.stateT)
		else:
			w1 = smoothstep(0.42, 0.72, f.stateT)
		mode = 7 if is_same(S.game.ko, f) else 3
		w17 = smoothstep(0.0, 0.5, f.stateT) if RenderAnim.layer("personality") else 1.0
	elif state == "charging":
		mode = 4
	elif S.game.ko != null and not is_same(S.game.ko, f) and S.game.koT > float(AnimData.winner.get("start", 0.8)) and state == "free":
		mode = 6
		w16 = _win_phase(S.game.koT, String(f.id)) if RenderAnim.layer("personality") else 4
	else:
		w1 = smoothstep(140.0, 720.0, vf)
		w2 = smoothstep(140.0, 520.0, -vf) * (1.0 - w1)
		if w1 > 0.01:
			w3 = clampf(atan2(f.vy, maxf(absf(f.vx), 60.0)), -0.9, 0.9) * 0.7 * w1
		w8 = smoothstep(1000.0, 2200.0, vf)
		w9 = smoothstep(50.0, 180.0, vf) * (1.0 - smoothstep(300.0, 600.0, vf))
		w10 = smoothstep(50.0, 160.0, -vf) * (1.0 - smoothstep(260.0, 480.0, -vf))
		mode = 5
		if state == "free":
			w11 = smoothstep(0.35, 1.0, _brinkp) * 0.7
		# the variants: hovering (feet off the ground), climbing, diving; on the ground a winded idle when the ki is spent and
		# a relaxed one far from the opponent
		if state == "free" and w1 < 0.05 and w2 < 0.05:
			var air: float = smoothstep(30.0, 70.0, f.y - WorldWater.floorAt(S, f.x, f.z))
			if air > 0.0:
				w4 = air
				_air_w = air
				w5 = air * smoothstep(150.0, 600.0, f.vy)
				w6 = air * smoothstep(150.0, 600.0, -f.vy)
			elif f.ki < 6.0:
				w7 = 1.0
			elif int(f.stance) < 2 and absf(f.vx) < 100.0:
				var opp = _opponent(S, f)
				if opp != null and absf(SimWrap.sdx(f.x, opp.x)) > IDLE_FAR:
					w7 = 0.5
	var key: int = mode | (stance << 3) | (int(w1 * 16.0) << 5) | (int(w2 * 16.0) << 10) | (int((w3 + 1.0) * 24.0) << 15) | (int(w4 * 8.0) << 21) | (int(w5 * 8.0) << 25) | (int(w6 * 8.0) << 29) | (int(w7 * 2.0) << 33) | (int(w8 * 8.0) << 35) | (int(w9 * 8.0) << 39) | (int(w10 * 8.0) << 43) | (int(w11 * 8.0) << 47) | (int(w12 * 8.0) << 50) | (int(w13 * 8.0) << 54)
	var key2: int = int(w15 * 8.0) | (int(w14 * 8.0) << 4) | (w16 << 8) | (int(w17 * 8.0) << 11)
	if key == _bkey and key2 == _bkey2:
		_settle += 1
		return
	_bkey = key
	_bkey2 = key2
	_settle = 0
	var vk: String = ""
	if mode == 7:
		vk = "ko"
	elif mode == 6:
		vk = "victory"
	elif w4 > 0.5:
		vk = "hover" if w5 < 0.5 and w6 < 0.5 else ("climb" if w5 >= w6 else "dive")
	elif w8 > 0.5:
		vk = "sprint"
	elif w9 > 0.5 or w10 > 0.5:
		vk = "step"
	elif w7 >= 1.0:
		vk = "winded"
	elif w7 > 0.0:
		vk = "relaxed"
	if vk != "":
		debug["variants"][vk] = int(debug["variants"].get(vk, 0)) + 1
	var sp: AnimPose = AnimData.pose("stance." + STANCES[stance])
	for i in range(AnimRig.N):
		_tq[i] = sp.q[i]
	_tq_hips = sp.hips
	_tq_curl = sp.curl
	match mode:
		1:
			_blend_target(slide_pose_id(S), 1.0)
			_blend_target("skid.back", w12)
			_blend_target("skid.front", w13)
		2:
			_blend_target("launch.spread", 1.0)
			_blend_target("launch.stream", w1)
			_blend_target("launch.tuck", w2)
		3:
			_blend_target("down.prone", 1.0)
			_blend_target("getup.push", w15)
			_blend_target("down.getup", w1)
		4:
			_blend_target("charge.hold", 1.0)
		6:
			match w16:
				1:
					_blend_target("win.stand", 1.0)
				2:
					_blend_target("win.survey", 1.0)
				_:
					_blend_target("emote.victory" if (w16 == 4 or _win_end(String(f.id)) == "victory") else "win.survey", 1.0)
		7:
			# a KO falls: a stagger first, then flat on the back
			_blend_target("react.stagger", (1.0 - w17) * 0.8)
			_blend_target("down.ko", w17)
		_:
			_blend_target("move.dash", w1)
			_blend_target("move.retreat", w2)
			_blend_target("move.sprint", w8)
			_blend_target("move.step_f", w9)
			_blend_target("move.step_b", w10)
			_blend_target("wound.sag", w11)
			_blend_target("down.getup", w14 * 0.75)
			_blend_target("stance.air", w4)
			_blend_target("move.ascend", w5)
			_blend_target("move.descend", w6)
			if w7 >= 1.0:
				_blend_target("idle.winded", 1.0)
			elif w7 > 0.0:
				_blend_target("idle.relaxed", 0.8)
			if w3 != 0.0:
				var pi_: int = AnimRig.index["pelvis"]
				_tq[pi_] = _tq[pi_] * Quaternion(Vector3(0, 0, 1), w3)


func _blend_target(id: String, w: float) -> void:
	if w <= 0.001:
		return
	var p: AnimPose = AnimData.pose(id)
	AnimPose.mix(_tq, p.q, w)
	_tq_hips = _tq_hips.lerp(p.hips, w)
	_tq_curl = _tq_curl.lerp(p.curl, w)


func _mix_pose(p: AnimPose, w: float) -> void:
	AnimPose.mix(q, p.q, w)
	hips = hips.lerp(p.hips, w)
	curl = curl.lerp(p.curl, w)


func _set_pose(p: AnimPose) -> void:
	for i in range(AnimRig.N):
		q[i] = p.q[i]
	hips = p.hips
	curl = p.curl


# ------------------------------------------------------------------ the exchange

## How heavy a blow is, continuously: the damage over 70 (a chain link, which carries no damage, counts as 1). It stretches the
## load, the follow-through and the recovery and deepens the overshoot (overhaul unit D); the contact tick never moves.
static func _blow_weight(args: Dictionary) -> float:
	if not RenderAnim.ragdoll_enabled:
		return 0.7   # neutral: the A/B off switch leaves the blow's timing as it was
	var d: float = float(args.get("dmg", -1.0))
	if d < 0.0:
		var o = args.get("o")
		return 1.0 if (o != null and bool(o.get("big", false))) else 0.6
	return clampf(d / 70.0, 0.2, 1.4)


## Go-live step 1 (docs/combat/pending/golive-step1.md), only with RenderAnim.wave1_live (--wave1-live, OFF by default): the key set of a blow of the
## Anti-hero's shape from wave 1's lists. The list is walked, not hashed blow by blow: it starts at a hash of the exchange and the fighter and takes
## every third entry (every fifth when the list has a multiple of three), so nothing repeats inside ten blows; a two-limb key set is skipped when a
## limb of its kind is drawn as broken; the gated key sets (the sweep with both fighters on the ground, the drop kick with the striker in the air)
## join the list only while their gate is open. Returns "" when not applicable (the flag is off, another fighter's shape, no data).
func _live_pick(S: SimState, f, ex, ordinal: int, heavy: bool) -> String:
	if not RenderAnim.wave1_live:
		return ""
	var lv: Dictionary = AnimData.live
	if lv.is_empty():
		return ""
	var sk: String = String(AnimRagdoll.shape_of.get(String(f.id), AnimRagdoll.shape_of.get("default", "")))
	if not (lv.get("shapes", []) as Array).has(sk):
		return ""
	var which: String = "heavy" if heavy else "light"
	var cand: Array = (lv.picks[which] as Array).duplicate()
	var opp = ex.D if ex.A == f else ex.A
	for g in lv.get("gated", []):
		if String(g.weight) != which:
			continue
		var open: bool = false
		match String(g.gate):
			"both_ground":
				open = f.y - WorldWater.floorAt(S, f.x, f.z) < 8.0 and opp != null and opp.y - WorldWater.floorAt(S, opp.x, opp.z) < 8.0
			"striker_air":
				open = f.y - WorldWater.floorAt(S, f.x, f.z) > 20.0
		if open:
			cand.append(String(g.keyset))
	var n: int = cand.size()
	if n == 0:
		return ""
	var stepw: int = 3 if n % 3 != 0 else 5
	var h: int = _hash(int(ex.n), slot, 11)
	for tries in range(n):
		var id: String = String(cand[(h + stepw * (ordinal + tries)) % n])
		var ks = AnimData.keysets.get(id)
		if ks == null:
			continue
		var two: String = String(ks.get("limb2", ""))
		if two != "" and ((_arm_broken and (two.begins_with("hand") or two.begins_with("elbow"))) or (_leg_broken and (two.begins_with("foot") or two.begins_with("knee")))):
			continue
		debug["live_picks"] = int(debug.get("live_picks", 0)) + 1
		return id
	return ""


## An entry (data/anim/waves/*.entries.json, parked: no live beat names one yet): a sequence of poses over `dur` seconds. A phase with
## `ticks` holds that long, the others share the rest by their weight `w`; the poses cross-fade over three ticks at each boundary. The
## strike that follows takes over from here by its own load (the join is inertialised).
func _entry_layer(es: float, dur: float, id: String, T: float, dq: float, wt: float = 1.0, fit: bool = false) -> void:
	var en = AnimData.entries.get(id)
	if en == null or T < es - 0.0001 or T >= es + dur + 0.05:
		return
	var ph: Array = en.phases
	var fixed: float = 0.0
	var sumw: float = 0.0
	for p in ph:
		if p.has("ticks"):
			fixed += float(p.ticks) * DT
		else:
			sumw += float(p.get("w", 1.0))
	var flex: float = maxf(dur - fixed, DT)
	var bounds: Array = [0.0]
	for p in ph:
		var seg: float = float(p.ticks) * DT if p.has("ticks") else flex * float(p.get("w", 1.0)) / maxf(sumw, 0.001)
		bounds.append(float(bounds[-1]) + seg)
	if fit and float(bounds[-1]) > 0.0001:
		# a zip plays an entry at its own speed: every phase shrinks together so the whole sequence fits the zip's ticks
		var fk: float = dur / float(bounds[-1])
		for bi in range(bounds.size()):
			bounds[bi] = float(bounds[bi]) * fk
	var tt: float = floorf(clampf(T - es, 0.0, dur) / dq + 0.0001) * dq
	var e: float = 1.5 * DT
	var base_q: Array[Quaternion] = []
	var base_h: Vector3 = hips
	var base_c: Vector2 = curl
	if wt < 0.999:
		base_q = q.duplicate()
	_mix_pose(AnimData.pose(String(ph[0].pose)), 1.0)
	for i in range(1, ph.size()):
		var w: float = smoothstep(float(bounds[i]) - e, float(bounds[i]) + e, tt)
		if w > 0.001:
			_mix_pose(AnimData.pose(String(ph[i].pose)), w)
	if wt < 0.999:
		for i in range(AnimRig.N):
			q[i] = base_q[i].slerp(q[i], wt)
		hips = base_h.lerp(hips, wt)
		curl = base_c.lerp(curl, wt)
	debug["entries"] = int(debug.get("entries", 0)) + 1


func _exchange_layers(S: SimState, f, ex, T: float) -> void:
	burst_set = 0.0
	dig_w = 0.0
	hold_coil = 0.0
	var role: String = "A" if ex.A == f else "D"
	var t0: float = T - ex.t
	var strikes: Array = []
	var rushes: Array = []
	var entries: Array = []   # parked entry sequences (data/anim/waves/*.entries.json), played by an `entry` beat or a rush beat that names one
	var ordinal: int = 0
	# a parried exchange: only the blows timed before the parry are drawn (the sim keeps listing, and later firing, the rest of
	# the string; Encounter will end it there)
	var ct: float = 1.0e9
	if ex.cancel:
		if _cx_n != int(ex.n):
			_cx_n = int(ex.n)
			_cx_t = ex.t
		ct = _cx_t
	for b in ex.beats:
		if b.op == "strike":
			var who: String = String(b.args.a)
			if who == role and (not ex.cancel or b.t <= ct + 0.0001):
				var scls: String = "heavy" if _is_heavy(ex, b.args) else "light"
				strikes.append([t0 + b.t, ordinal, _rip_args(b.args, scls), scls])
			ordinal += 1
		elif b.op == "chainStrike":
			if role == "A" and (not ex.cancel or b.t <= ct + 0.0001):
				var cargs: Dictionary = {"o": {"big": true}}
				if b.args != null:
					cargs.merge(b.args, true)   # B0: a chainStrike carries a, d and the beat fields (style, grade, k, n, closing, charge, hand, ender) as a strike does
				strikes.append([t0 + b.t, ordinal, cargs, "chain"])
			ordinal += 1
		elif b.op == "entry" and String(b.args.get("who", "A")) == role:
			entries.append([t0 + b.t, float(b.args.dur), AnimData.resolve_entry(pair_key, String(b.args.get("id", "")))])
		elif b.op == "rush" and role == "A":
			rushes.append([t0 + b.t, float(b.args.dur), AnimData.resolve_entry(pair_key, String(b.args.get("entry", "")))])
		elif b.op == "finRush" and String(b.args.w) == role:
			rushes.append([t0 + b.t, float(b.args.dur), ""])
	# approach: launch-off, flight, arrival (a rush is snappy)
	var rprof: Dictionary = _part_prof("rush")
	var rdq: float = 1.0 / float(rprof.get("solve_hz", 60.0))
	for en in entries:
		_entry_layer(float(en[0]), maxf(float(en[1]), DT), String(en[2]), T, rdq)
	for r in rushes:
		var rs: float = r[0]
		var dur: float = maxf(r[1], DT)
		if String(r[2]) != "" and AnimData.entries.has(String(r[2])):
			_entry_layer(rs, dur, String(r[2]), T, rdq)
			continue
		if T >= rs and T < rs + dur + 0.05:
			var tq: float = rs + floorf((T - rs) / rdq) * rdq
			var p: float = clampf((tq - rs) / dur, 0.0, 1.0)
			# the streak holds to the last tick: the fastest ticks of a rush are its end, and they must not be drawn in a standing pose
			var fly: float = smoothstep(0.0, 0.18, p) * (1.0 - smoothstep(0.93, 1.0, p))
			_rushing = true
			_mix_pose(AnimData.pose("move.dash"), fly)
			var off: float = 1.0 - smoothstep(0.0, minf(4.0 * DT / dur, 0.3), p)
			_mix_pose(AnimData.pose("approach.launch"), off * 0.9)
	if RenderAnim.rush_brace:
		for r in rushes:
			var rd: float = maxf(float(r[1]), DT)
			if float(r[0]) + rd >= _rb_end:
				_rb_end = float(r[0]) + rd   # (the blow's own pose keys are laid after this, so the brace is put on just before the contact solve: `_brace_layer`)
				_rb_dur = rd
	_beat_layers(ex, role, t0, T)
	# a wound blow the sim is holding past its landing tick (the button still down at the wind-up's end: the tap rule's wait, the heavy's charge): the body stays in its chamber and loads, it does not throw the blow
	if _held_layer(S, f, T):
		return
	# strikes: the one whose window (load, snap, follow, recover) holds now, latest start first. Each blow keeps the
	# profile of its own kind: light and chain blows snappy, heavy blows fluid.
	var best: int = -1
	var best_start: float = -1.0e9
	var lens: Array = []
	var gaps: Array = []   # the ticks from the last blow's contact to each blow's own (a style row may narrow a blow thrown tight on the last: gap_amp)
	var profs: Array = []
	var psts: Array = []
	var prev_tc: float = -1.0e9
	for n in range(strikes.size()):
		var tc: float = strikes[n][0]
		var psn: String = _press_style(S, f, ex, strikes[n])
		var sp: Dictionary = _part_prof(String(strikes[n][3]))
		if psn != "":
			var pa: Dictionary = strikes[n][2]
			var cw: int = _cue_windup(tc, pa, psn)
			if cw > 0:
				debug["cue_windups"] = int(debug.get("cue_windups", 0)) + 1
				pa = pa.duplicate()
				pa["windup"] = maxi(1, roundi(float(cw) / (0.75 + 0.35 * _blow_weight(pa))))   # the sim's own wind-up, drawn whole (the window's length is this over the blow's weight factor)
			sp = _press_prof(sp, psn, pa)
			if bool(strikes[n][2].get("zip", false)):
				sp["load_ticks"] = {"light": 2, "heavy": 3}   # a zip's tell was the wind-up: the blow lands on the arrival
				sp["load_ease"] = 1.0
			elif bool(strikes[n][2].get("_rip", false)):
				var rw: Dictionary = AnimData.press.get("riposte", {}).get("windup", {})
				sp["load_ticks"] = {"light": int(rw.get("light", 2)), "heavy": int(rw.get("heavy", 3))}   # the block was the wind-up: the blow leaves from it
				sp["load_ease"] = 1.0
		profs.append(sp)
		psts.append(psn)
		var Fn: float = float(sp.get("follow_ticks", 6)) * DT * (0.85 + 0.25 * _blow_weight(strikes[n][2]))
		var Hn: float = float(sp.get("hold_ticks", 0)) * DT
		var Rn: float = float(sp.get("recover_ticks", 10)) * DT
		var Sn_: float = float(sp.get("snap_ticks", 3)) * DT
		var bw: float = _blow_weight(strikes[n][2])
		var lnom: float = float(sp.get("load_ticks", {}).get("heavy" if strikes[n][3] == "heavy" else "light", 12)) * DT * (0.75 + 0.35 * bw)
		var gap: float = tc - prev_tc
		gaps.append(gap / DT)
		var L: float = clampf(minf(lnom, gap - 0.5 * Fn), Sn_ + 2.0 * DT, lnom)
		lens.append(L)
		var start: float = tc - L
		if T >= start and T < tc + Fn + Hn + Rn and start > best_start:
			best = n
			best_start = start
		prev_tc = tc
	if best < 0:
		# between a burst's blows (the 16-tick gap after its first light, once that blow's own window is over): the set pose still shows
		var prev: int = -1
		for n2 in range(strikes.size()):
			if float(strikes[n2][0]) <= T and psts[n2] == "burst" and (prev < 0 or float(strikes[n2][0]) > float(strikes[prev][0])):
				prev = n2
		if prev >= 0:
			var brow: Dictionary = AnimData.press.get("styles", {}).get("burst", {})
			if brow.has("set"):
				_burst_set(brow.set, strikes, float(strikes[prev][0]), T)
		_x_hold_set(S, f, T, strikes)
		_dig_in(strikes, psts, T, "")
		return
	var prof: Dictionary = profs[best]
	_set_lag(float(prof.get("lag", 0.3)))
	var Sn: float = float(prof.get("snap_ticks", 3)) * DT
	var bw2: float = _blow_weight(strikes[best][2])
	var H: float = float(prof.get("hold_ticks", 0)) * DT   # the contact key held (a tech blow's beat), then the follow-through
	var F: float = float(prof.get("follow_ticks", 6)) * DT * (0.85 + 0.25 * bw2) + H
	var R: float = float(prof.get("recover_ticks", 10)) * DT * (0.9 + 0.2 * bw2)
	var dq: float = 1.0 / float(prof.get("solve_hz", 60.0))
	var tc2: float = strikes[best][0]
	var L2: float = lens[best]
	var heavy2: bool = strikes[best][3] == "heavy"
	var side: bool = (_hash(int(ex.n), int(strikes[best][1]), slot + 1) & 1) == 1
	var pstyle: String = String(psts[best])
	var ppiece: String = String(strikes[best][2].get("piece", ""))
	var prow: Dictionary = _style_row(pstyle, ppiece.begins_with("strike.bolt_") or ppiece.begins_with("strike.blast_")) if pstyle != "" else {}
	if pstyle != "" and (bool(strikes[best][2].get("zip", false)) or bool(strikes[best][2].get("_rip", false))):
		prow = prow.duplicate()
		prow["squash"] = 0.0
	var bargs: Dictionary = strikes[best][2]
	if bool(bargs.get("_rip", false)):
		riposte = {"kind": String(strikes[best][3]), "reversal": bool(bargs.get("reversal", false)), "sure": bool(bargs.get("sure", false)), "ticks_to_contact": roundi((tc2 - T) / DT)}
	var bw3: float = bw2
	if pstyle != "":
		var BT: Dictionary = AnimData.press.get("beat", {})
		if bargs.has("hand"):
			side = String(bargs.hand) == "l"   # B0: the beat names the striking side (the planner's own; today it alternates by k)
		elif bool(prow.get("alternate", false)):
			side = ((best + (_hash(int(ex.n), 0, slot + 1) & 1)) & 1) == 1   # no side on the beat: a mashed string alternates its limbs
		if pstyle == "tech" and bargs.has("grade"):
			var gd: Dictionary = BT.get("grade", {}).get(String(bargs.grade), {})
			if gd.has("ghosts"):
				prow = prow.duplicate()
				prow["ghosts"] = int(gd.ghosts)
		if pstyle == "heavy" and bargs.has("charge"):
			var cw: Dictionary = BT.get("charge", {})
			bw3 = lerpf(float(cw.get("tapped", bw2)), float(cw.get("held", 1.0)), clampf(float(bargs.charge), 0.0, 1.0))
	if _pin_n == int(ex.n) and (bargs.has("stick") if _pin_kind == "stick" else ["heavy", "super"].has(pstyle)):
		side = _pin_side   # after the beat's own hand: a charge taken in from the open keeps the side it was planted on
	var picks: Array = AnimData.picks["heavy" if heavy2 else "light"]
	var ksid: String = String(picks[_hash(int(ex.n), int(strikes[best][1]), 3 + slot) % picks.size()])
	var live_id: String = _pair_pick(S, f, ex, int(strikes[best][1]), heavy2, String(strikes[best][2].get("piece", strikes[best][2].get("strike", ""))))   # his own waves first (docs/animation/pair-live.md), then go-live step 1
	if live_id == "":
		live_id = _live_pick(S, f, ex, int(strikes[best][1]), heavy2)
	if live_id != "":
		ksid = live_id
	if ex == _hs_ex:
		# a seat's blow in a horde match: the piece is chosen once. The lists open a piece by height above the floor (striker_air, both_ground), and over a slope that height changes during the blow, so a pick made every frame switched the piece at the landing tick
		var hk: int = int(ex.n) * 64 + int(strikes[best][1])
		if _hs_pick.has(hk):
			ksid = String(_hs_pick[hk])
		else:
			if _hs_pick.size() > 8:
				_hs_pick.clear()
			ksid = _horde_bridge(f, ex, int(strikes[best][1]), heavy2, ksid)
			ksid = _juggle_pick(S, f, ex, int(strikes[best][1]), strikes[best][2], heavy2, ksid)
			if strikes[best][2].has("held") and not strikes[best][2].has("press"):
				ksid = String(strikes[best][2].held)   # (at a broken body the director's piece stands)
			if strikes[best][2].has("fin") and _fin_piece(f, String(strikes[best][2].fin)) != "":
				ksid = _fin_piece(f, String(strikes[best][2].fin))   # (the finisher's fist stands over all of them: fist to fist into the follow-through)
			_hs_pick[hk] = ksid
	var tapped: bool = false   # this blow is the tapped B whose raise is up: it keeps the raised piece and never comes down again
	if not _tap.is_empty() and int(_tap.rel) >= 0 and not strikes[best][2].has("fin") and tc2 > float(_tap.rel_t):
		var tk: int = int(ex.n) * 64 + int(strikes[best][1])
		if int(_tap.blow) < 0:
			_tap.blow = tk
		if int(_tap.blow) == tk:
			tapped = true
			ksid = String(_tap.ks)
			side = false
			if ex == _hs_ex:
				_hs_pick[tk] = ksid
	if strikes[best][2].has("fin") and _fin_piece(f, String(strikes[best][2].fin)) == ksid:
		side = false
		_fin_blow = true
	if RenderAnim.force_keyset != "" and AnimData.keysets.has(RenderAnim.force_keyset):
		ksid = RenderAnim.force_keyset
	var ks: Dictionary = AnimData.keysets[ksid]
	var mrule: Dictionary = _medium_rule(pstyle, ksid, bargs)   # Combat's rule for a medium on 12 ticks (w4 to w8), {} for any other blow
	if ks.has("hold_t"):
		var dh: float = float(ks.hold_t) * DT - H   # a key set's own hold of the contact key (data `hold_t`): the arm does not stay up after the blow (Legal b09, h05, L1)
		H += dh
		F += dh
	# a broken arm does not strike and a broken leg does not kick: the blow uses the other limb (the sim keeps no side)
	var lb: String = String(ks.get("limb", "hand_r"))
	if lb.begins_with("hand") and _arm_broken:
		side = _hang_right
	elif lb.begins_with("foot") and _leg_broken:
		side = _leg_right
	if _arm_broken or _leg_broken:
		debug["wound_strikes"] += 1
		if (lb.begins_with("hand") and _arm_broken and (side == _hang_right) == false) or (lb.begins_with("foot") and _leg_broken and (side == _leg_right) == false):
			debug["wound_bad"] += 1
	_part = ksid
	var pc: AnimPose = AnimData.pose(String(ks["keys"][0]["pose"]), side)
	if pstyle != "" and ["medium", "super", "heavy"].has(pstyle) and bool(strikes[best][2].get("brawl", false)):
		_held_ks = ksid
		_held_side = side
		_held_style = pstyle
	var pk: AnimPose = AnimData.pose(String(ks["keys"][1]["pose"]), side)
	var pf: AnimPose = AnimData.pose(String(ks["keys"][2]["pose"]), side)
	var tq2: float = tc2 + floorf((T - tc2) / dq + 0.0001) * dq
	if T >= tc2 - 0.0001 and T < tc2 + 0.0001:
		tq2 = tc2
	var dtc: float = tq2 - tc2
	var blow_id: int = int(ex.n) * 64 + int(strikes[best][1])
	var charged_l: bool = int(bargs.get("stickL", 0)) > 0
	if (RenderAnim.brawl_charge and charged_l) or (RenderAnim.ender_contact and bool(strikes[best][2].get("brawl", false)) and (bool(bargs.get("launcher", false)) or RenderAnim.ender_heavy)):
		# a brawl blow (a charged stick's let-go, or a launcher, and with ender_heavy any blow that may end the brawl as it lands): what is needed to finish drawing it, and whether this frame already showed its contact
		var seen_contact: bool = dtc >= 0.0 or (not _rl.is_empty() and int(_rl.id) == blow_id and bool(_rl.drawn))
		var hit_at: int = int(_rl.hit) if not _rl.is_empty() and int(_rl.id) == blow_id else -1
		_rl = {"id": blow_id, "ks": ksid, "side": side, "tc": tc2, "H": H, "F": F, "R": R, "over": float(prof.get("overshoot", 0.1)) * (0.6 + 0.8 * bw2), "drawn": seen_contact, "hit": hit_at, "tick": S.tick,
			"charged": charged_l, "limb": String(ks.get("limb", "hand_r")), "limb2": String(ks.get("limb2", "")), "target": String(ks.get("target", "chest")) if RenderAnim.force_target == "" else RenderAnim.force_target,
			"launcher": bool(bargs.get("launcher", false)), "aim": int(bargs.get("aim", 0)),
			"step": float(ks.get("step_max", -1.0)), "step_k": float(mrule.get("step", 1.0)), "ci_end": float(ks.get("ci_end", -1.0)), "opp": ex.D if role == "A" else ex.A, "dmg": float(strikes[best][2].get("dmg", 0.0))}
	if _seen_tc != blow_id:
		# a blow the sim announced fewer than 4 ticks ahead cannot be wound up (the pose pops to its contact key)
		_seen_tc = blow_id
		debug["blows"] += 1
		var kcount: Dictionary = debug.get("keysets", {})
		kcount[ksid] = int(kcount.get(ksid, 0)) + 1
		debug["keysets"] = kcount
		if T > tc2 - 3.5 * DT:
			debug["late"] += 1
			if debug["late_notes"].size() < 30:
				debug["late_notes"].append("tick %d %s (%s), %s, the blow %.0f ms ahead" % [S.tick, ex.kind, ex.tag, role, (tc2 - T) * 1000.0])
	if T < tc2 - 0.0001:
		_tc_left = tc2 - T
	debug["parts"] += 1
	var ul: float = 1.0
	var hw: float = 1.0   # how far the hand has taken its tip: closes over the wind-up, opens over the return
	if pstyle != "":
		_press_track(blow_id, T)
	if dtc < -Sn:
		var u: float = clampf((tq2 - (tc2 - L2)) / maxf(L2 - Sn - float(prow.get("breath_ticks", 0)) * DT, DT), 0.0, 1.0)   # a style's held breath (data `breath_ticks`): the chamber is reached that many ticks early and held in plain sight
		ul = u
		hw = smoothstep(0.0, 0.7, u)
		u = clampf(u / maxf(0.05, float(ks.get("tell_at", 1.0))), 0.0, 1.0)   # a super-heavy's tell (data `tell_at`): the chamber is reached this far into the wind-up and held in plain sight to the blow
		u = pow(u, float(prof.get("load_ease", 2.0)))
		if mrule.has("u_cap"):
			u = minf(u, float(mrule.u_cap))   # a medium on 12 ticks: the chamber is cut (a flatter wind-up)
		if tapped:
			u = maxf(u, _tap_u(T))
		_mix_pose(pc, u)
		if pstyle != "" and bool(prow.get("carry", false)):
			_press_carry(prow, blow_id, tq2 - (tc2 - L2))
	elif dtc < 0.0:
		_set_pose(pc)
		var u2: float = clampf((tq2 - (tc2 - Sn)) / Sn, 0.0, 1.0)
		AnimPose.mix_lag(q, pk.q, u2, _lag, 1.0)
		hips = pc.hips.lerp(pk.hips, u2)
		curl = pc.curl.lerp(pk.curl, u2)
	elif dtc < F:
		_set_pose(pk)
		var u3: float = clampf((dtc - H) / maxf(F - H, DT), 0.0, 1.0)
		var w3: float = _ease_out_back(u3, float(prof.get("overshoot", 0.1)) * (0.6 + 0.8 * bw2))
		AnimPose.mix(q, pf.q, w3)
		hips = pk.hips.lerp(pf.hips, w3)
		curl = pk.curl.lerp(pf.curl, w3)
	else:
		_set_pose(pf)
		var u4: float = clampf((dtc - F) / R, 0.0, 1.0)
		var w4: float = u4 * u4 * (3.0 - 2.0 * u4)
		if pstyle != "":
			AnimPose.mix(q, _base, w4)   # the return of a styled blow goes by swing and twist: a plain slerp from a long follow-through folds the arm's own twist
		else:
			for i in range(AnimRig.N):
				q[i] = q[i].slerp(_base[i], w4)
		hips = pf.hips.lerp(_base_hips, w4)
		curl = pf.curl.lerp(_base_curl, w4)
		hw = 1.0 - w4
	if dtc < 0.0 and pstyle != "" and RenderAnim.lead_in:
		_lead_in(ksid, pk, lb, side, dtc)
	var gamp: float = _gap_amp(prow, float(gaps[best]))
	if gamp < 0.999 and _base.size() == AnimRig.N:
		AnimPose.mix(q, _base, 1.0 - gamp)   # a burst: the closer the blows, the shorter each one (the pose stays nearer the guard it came from)
		hips = hips.lerp(_base_hips, 1.0 - gamp)
		curl = curl.lerp(_base_curl, 1.0 - gamp)
	if pstyle != "":
		_cash_in_now = bool(bargs.get("cash_in", false))
		_press_body(prow, pstyle, ul, dtc, Sn, H, F, bw3, ks, side, blow_id, best, tc2, T)
		if not press.is_empty():
			if _cash_in_now:
				press["cash_in"] = true   # the instant heavy (RT + B inside a perfect window): VFX flashes it
			press["sure"] = bool(bargs.get("sure", false))
			press["riposte"] = bool(bargs.get("_rip", false))
		if prow.has("set"):
			_burst_set(prow.set, strikes, tc2, T)
		_x_hold_set(S, f, T, strikes)
		if prow.has("hold") and dtc < 0.0:
			_hold_coil(prow.hold, (tq2 - (tc2 - L2)) / DT, L2 / DT, dtc, T, float(ks.get("hold_w", 1.0)))
	if RenderAnim.hand_tips:
		_hand_tip(ks, side, heavy2, strikes[best][2], hw)
	if RenderAnim.press_styles and bool(bargs.get("check", false)):
		_guard_layer(ks, side, hw)
	# the step from the wind-up into the contact key is the blow itself (on twos it is one step): inertialisation must not take it for a join
	# and smooth it over the next 0.1 s, or the fist reaches the defender late (--blowjoin restores the old behaviour for an A/B)
	_blow_snap = dtc >= -(Sn + dq) - 0.0001 and dtc <= 0.0001
	# timing fidelity: on the frame of contact the pose must be the contact key (checked before the contact solve moves it)
	if absf(T - tc2) < DT * 0.5:
		var err: float = 0.0
		var eb: int = 0
		var kref: Array[Quaternion] = pk.q
		if gamp < 0.999 and _base.size() == AnimRig.N:
			# a burst's blow lands short of the key by design (the closer the blows, the shorter each one: the pose is mixed toward its guard by 1 - gamp): the key it is held to is that mix
			kref = pk.q.duplicate()
			AnimPose.mix(kref, _base, 1.0 - gamp)
		for i in range(AnimRig.N):
			var ea: float = q[i].angle_to(kref[i])
			if ea > err:
				err = ea
				eb = i
		if err > float(debug["contact_err_max"]):
			debug["contact_err_bone"] = AnimRig.BONES[eb][0]
			debug["contact_err_info"] = "style %s ks %s side %s args %s prow_keys %s" % [pstyle, ksid, str(side), str(bargs), str(prow.keys())]
		_contact_now = true
		debug["contact_frames"] += 1
		debug["contact_err_max"] = maxf(float(debug["contact_err_max"]), err)
	_run_layers(strikes, best, gaps, prow, dtc, ul, blow_id, tc2, String(ks.get("_combat", "")))
	_dig_in(strikes, psts, T, String(ks.get("limb", "hand_r")))
	# the contact solve's weight: in over the snap, full at the contact tick and through the first of the follow-through,
	# out over the rest of it
	var cw: float = 0.0
	var pin_t: float = float(prof.get("ci_pin", 0)) * DT
	var cw_end: float = F + R * 0.4
	if pin_t > 0.0:
		cw_end = maxf(cw_end, pin_t + 3.0 * DT)
	if dtc >= -Sn and dtc < cw_end:
		if dtc < 0.0:
			cw = smoothstep(0.0, 1.0, (dtc + Sn) / Sn)
		elif pin_t > 0.0 and not ks.has("ci_end"):
			cw = 1.0 - smoothstep(pin_t, pin_t + 3.0 * DT, dtc)   # a plain light's pin: the contact solve holds the hand on him for `pin_ticks`, then lets go over 3
		elif ks.has("ci_end"):
			cw = 1.0 - smoothstep(H, maxf(H + DT, float(ks.ci_end) * DT), dtc)   # a key set's own release of the contact solve (data `ci_end`, ticks after the contact): the follow key takes the limb
		elif dtc < H + (F - H) * 0.5:
			cw = 1.0
		else:
			cw = 1.0 - smoothstep(H + (F - H) * 0.5, F + R * 0.4, dtc)
	if pin_t > 0.0:
		_pin_until = tc2 + pin_t
		hand_shine = 0.0
		if dtc >= 0.0 and dtc < pin_t + 3.0 * DT:
			hand_shine = 1.0 - smoothstep(pin_t, pin_t + 3.0 * DT, dtc)   # the hand that is held on him shines while the window is open (a held hit)
			hand_shine_limb = String(press.get("limb", String(ks.get("limb", "hand_r")))) if not press.is_empty() else String(ks.get("limb", "hand_r"))
	if cw > 0.001:
		_co_w = cw
		_co_T = T
		_co_age = 0.0
		_co_ok = AnimData.follow_through.get("pieces", {}).has(ksid)
	elif RenderAnim.follow_through and _co_ok and _co_w > 0.001 and dtc < 0.0 and T - _co_T < 0.3:
		# the next blow's wind-up has taken the window while the last blow's contact solve was still in force: it lets go over a few ticks (the body's lunge and step only), not on one tick,
		# which pulled the pelvis 10 to 20 units in a frame at the handover of a mashed string
		var ho: float = float(AnimData.follow_through.get("handover_ticks", 5)) * DT
		_co_age += DT
		var wo: float = _co_w * (1.0 - smoothstep(0.0, ho, _co_age))
		if wo > 0.001:
			_ci_w = wo   # the last blow's own limb, target and step stay as they were: only their weight goes
			_ci_wb = wo
			_ci_out = true
		else:
			_co_w = 0.0
	var wbody: float = cw
	if RenderAnim.lead_in and dtc < 0.0 and cw < 0.999 and AnimData.lead_in.get("pieces", {}).has(ksid):
		# a listed blow's body goes to meet the target over the last ticks too (the lunge and the step, by the row's `solve` list), so the contact tick does not take all of it at once
		var sr: Dictionary = AnimData.lead_in["pieces"][ksid]
		var sw: Array = sr.get("solve", [])
		var sn: int = roundi(-dtc / DT)
		if sn >= 1 and sn <= sw.size():
			wbody = maxf(cw, float(sw[sn - 1]))
	if cw > 0.001 or wbody > 0.001:
		_ci_w = maxf(cw, _ci_w)
		_ci_wb = maxf(maxf(wbody, cw), _ci_wb)
		_ci_limb = String(ks.get("limb", "hand_r"))
		_ci_step = float(ks.get("step_max", -1.0))
		_ci_step_k = float(mrule.get("step", 1.0))
		_ci_limb2 = String(ks.get("limb2", ""))
		_ci_target = String(ks.get("target", "chest")) if RenderAnim.force_target == "" else RenderAnim.force_target
		_ci_side = side
		_ci_opp = ex.D if role == "A" else ex.A
		_ci_tc = tc2
		_ci_dmg = float(strikes[best][2].get("dmg", 0.0))


## The guard layer a check is thrown over (data/anim/press_styles.json `guard`): the arm that is not striking stays in the guard pose, closing over the wind-up and opening over the return. A hand
## or elbow blow guards the other arm; a foot, knee or head blow guards both. Only the arm bones and the finger curl change, so the strike and its contact solve are the key set's own.
func _guard_layer(ks: Dictionary, side: bool, w: float) -> void:
	var G: Dictionary = AnimData.press.get("guard", {})
	if G.is_empty() or w <= 0.001 or not AnimData.pose_exists(String(G.get("pose", ""))):
		return
	var gp: AnimPose = AnimData.pose(String(G.pose))
	var lb: String = String(ks.get("limb", "hand_r"))
	var right_strikes: bool = lb.ends_with("r") != side if lb.contains("_") else true
	var sides: Array = []
	if lb.begins_with("hand") or lb.begins_with("elbow"):
		sides = ["l" if right_strikes else "r"]
	else:
		sides = ["l", "r"]
	var ww: float = clampf(w * float(G.get("weight", 0.9)), 0.0, 1.0)
	for sd in sides:
		for bn in G.get("bones", []):
			var bi: int = AnimRig.index[String(bn) + "_" + String(sd)]
			_press_slerp(bi, gp.q[bi], ww)
		if sd == "l":
			curl.x = lerpf(curl.x, gp.curl.x, ww)
		else:
			curl.y = lerpf(curl.y, gp.curl.y, ww)
	debug["guards"] = int(debug.get("guards", 0)) + 1


## The hand state of a blow's tip (data/anim/tips.json): the beat's own `tip` (the generator's move part), else the fighter's rule for a key set posed
## with another tip (the rival's heavies close to a fist). Only the striking hand's finger curl changes, by `w`; nothing about the pose, the reach
## or the contact solve does. Blade and palm are both an open hand on this rig (one curl a hand).
func _hand_tip(ks: Dictionary, side: bool, heavy: bool, args: Dictionary, w: float) -> void:
	var T: Dictionary = AnimData.tips
	if T.is_empty() or not bool(T.get("enabled", true)) or w <= 0.001:
		return
	var curls: Dictionary = T.get("curl", {})
	var want: String = String(args.get("tip", ""))
	if not curls.has(want):
		var rule: Dictionary = T.get("swap", {}).get(pair_key, {}).get("heavy" if heavy else "light", {})
		want = String(rule.get(String(ks.get("tip", "")), ""))
	if not curls.has(want):
		return
	var target: float = float(curls[want])
	for key in ["limb", "limb2"]:
		var lb: String = String(ks.get(key, ""))
		if not lb.begins_with("hand"):
			continue
		var right: bool = lb.ends_with("r")
		if side:
			right = not right
		if right:
			curl.y = lerpf(curl.y, target, w)
		else:
			curl.x = lerpf(curl.x, target, w)
	debug["hand_tips"] = int(debug.get("hand_tips", 0)) + 1


## An intro gesture (Narrative's intents: acknowledge, appraise, dismiss, defer, brace, ease, claim, check, soften, harden; docs/narrative/dynamic-intros.md section 11): the sim's
## `intro_gesture {actor, intent, at}` starts the fighter's own small motion for the intent from data/anim/pair_live.json `gestures` (a sequence or a pose, a weight, the groups of bones it
## plays on: head, torso, arms, legs, in `gesture_groups`), played over whatever he is standing in and eased in and out. A fighter with no motion for the intent plays nothing (a silent skip).
func on_gesture(intent: String, T: float, tick_clock: bool = false) -> void:
	if not RenderAnim.pair_live or not RenderAnim.intro_gestures or pair_key == "":
		return
	var tbl: Dictionary = AnimData.pair.get("roles", {}).get(pair_key, {}).get("gestures", {})
	if not tbl.has(intent):
		debug["gesture_skips"] = int(debug.get("gesture_skips", 0)) + 1
		return
	var g: Dictionary = tbl[intent]
	var id: String = String(g.get("seq", ""))
	var dur: float = 0.0
	var is_pose: bool = false
	if AnimData.entries.has(id):
		dur = float(AnimData.entries[id].dur) / 60.0
	elif AnimData.pose_exists(id):
		dur = float(g.get("hold", 0.5))
		is_pose = true
	else:
		debug["gesture_skips"] = int(debug.get("gesture_skips", 0)) + 1
		return
	_gest = {"id": id, "t0": T, "dur": dur, "w": float(g.get("w", 1.0)), "mask": g.get("mask", ["head", "torso", "arms"]), "pose": is_pose, "intent": intent, "tb": tick_clock}
	debug["gestures"] = int(debug.get("gestures", 0)) + 1


func _gesture_layer(S: SimState, f, T: float) -> void:
	var g: Dictionary = _gest
	if bool(g.tb):
		T = float(S.tick) / 60.0   # the intro runs on the sim's tick: its clock is frozen at 0 until the match starts
	var u: float = T - float(g.t0)
	var fade: float = 0.15
	if u < -0.0001:
		return
	if u > float(g.dur) + fade or f.state == "launched" or f.state == "down" or f.state == "dropped" or _en_busy(S, f):
		_gest = {}
		return
	var env: float = smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(float(g.dur), float(g.dur) + fade, u)) * float(g.w) * (0.6 if RenderAnim.reduced_motion else 1.0)
	if env <= 0.001:
		return
	var base_q: Array[Quaternion] = q.duplicate()
	var base_h: Vector3 = hips
	var base_c: Vector2 = curl
	if bool(g.pose):
		_mix_pose(AnimData.pose(String(g.id)), 1.0)
	else:
		_entry_layer(float(g.t0), float(g.dur), String(g.id), T, DT, 1.0)
	# only the groups of bones the gesture plays on take it (a bow does not move the feet); the rest keep what they were
	var on: Dictionary = {}
	var groups: Dictionary = AnimData.pair.get("gesture_groups", {})
	for gn in g.mask:
		for bn in groups.get(String(gn), []):
			on[int(AnimRig.index[String(bn)])] = true
	var all: bool = on.is_empty()
	for i in range(AnimRig.N):
		if all or on.has(i):
			q[i] = base_q[i].slerp(q[i], env)
		else:
			q[i] = base_q[i]
	if all or on.has(int(AnimRig.index["pelvis"])):
		hips = base_h.lerp(hips, env)
	else:
		hips = base_h
	curl = base_c.lerp(curl, env) if (all or on.has(int(AnimRig.index["hand_r"]))) else base_c


## The press style of a blow (data/anim/press_styles.json, only with RenderAnim.press_styles): the beat's own `style` when the director
## stamps one, else the striker's press log read now (Controls' SimPressRead through DirAlchemy.read: rhythm = tech, mash = speed), a
## heavy blow is always heavy. "" is the profile the blow plays today. Decided the first time the blow is seen, then kept.
func _press_style(S: SimState, f, ex, sk: Array) -> String:
	if not RenderAnim.press_styles or AnimData.press.is_empty() or not bool(AnimData.press.get("enabled", true)):
		return ""
	var key: int = int(ex.n) * 64 + int(sk[1])
	if _pr_cache.has(key):
		return String(_pr_cache[key])
	if _pr_cache.size() > 32:
		_pr_cache.clear()
	var rows: Dictionary = AnimData.press.get("styles", {})
	var st: String = ""
	var args: Dictionary = sk[2]
	var brawl_beat: bool = bool(args.get("brawl", false))
	if brawl_beat and args.has("strength") and not rows.has(String(args.get("style", ""))):
		RenderAnim.hook_seen = true   # a brawl beat with a strength and no style of its own: Encounter's hook has landed
	if RenderAnim.strength_styles and brawl_beat and ["speed", "heavy"].has(String(args.get("style", ""))):
		# forced (a switch, off by default): a brawl beat's own `style` is only a default (speed for a light, heavy for a wound blow): its strength and its burst number say which row it is
		if int(args.get("burst", 0)) > 0 and rows.has("burst"):
			st = "burst"
		else:
			var sm: Dictionary = AnimData.press.get("strength", {})
			var sv: String = String(args.get("strength", ""))
			if sm.has(sv) and rows.has(String(sm[sv])):
				st = String(sm[sv])
	if bool(args.get("cash_in", false)) and rows.has("cash_in"):
		st = "cash_in"   # the cash-in's own row (data `styles.cash_in`): a heavy thrown at once, no tell
	elif bool(args.get("cash_in", false)) and rows.has("super"):
		st = "super"   # no row of its own in the data: the super row's follow-through, with no tell
	if st != "":
		pass
	elif rows.has(String(args.get("style", ""))):
		st = String(args.style)
	elif bool(args.get("burst", false)) and rows.has("burst"):
		st = "burst"
	elif args.has("strength") and AnimData.press.get("strength", {}).has(String(args.strength)) and rows.has(String(AnimData.press.strength[String(args.strength)])):
		st = String(AnimData.press.strength[String(args.strength)])   # any beat that carries a strength and names no style of its own (light, medium, heavy, and in C2t bolt and blast): the map, whether or not it is in a flurry
	elif String(sk[3]) == "heavy":
		st = "heavy"
	elif f.act.dirI.size() >= DirAlchemy.SIZE:
		var rd: Dictionary = DirAlchemy.read(S, f)
		st = String(AnimData.press.get("read", {}).get(String(rd.get("style", "none")), ""))
		if st == "heavy":
			st = ""   # a hold that is not a heavy blow (a light one thrown during the press) plays as it does today
	_pr_cache[key] = st
	var pn: Dictionary = debug.get("press_n", {})
	pn[st] = int(pn.get(st, 0)) + 1
	debug["press_n"] = pn
	return st


## The style's timing over the part's, then what the beat tells (B0's fields, data/anim/press_styles.json `beat`): a tech blow's grade sets its held beat (a perfect press holds the full
## beat, a good one less, an off one least); the closing blow of a string and a string's ender hold their follow-through at least that long (the blow that ends it lands and stays);
## a held heavy winds up for its whole time and a tapped one for less.
func _gap_amp(row: Dictionary, gap_ticks: float) -> float:
	var ga = row.get("gap_amp")
	if not (ga is Dictionary):
		return 1.0
	var g0: float = float(ga.get("from", 3.0))
	var g1: float = float(ga.get("to", 6.0))
	return lerpf(float(ga.get("min", 0.6)), 1.0, clampf((gap_ticks - g0) / maxf(g1 - g0, 0.001), 0.0, 1.0))


## A style's row as THIS fighter plays it (the moveset distinction, fighter-pipeline.md section 8): the global row of data/anim/press_styles.json with his own `ease` overrides of data/anim/fighters.json laid over it
## (`prof` merged key by key, any other key replaced). The one clock is unchanged: a blow's wind-up, contact tick and total length are the sim's and the cue's; what a fighter's ease changes is how the
## blow arrives (the load's curve), what it does after the contact (overshoot, hold, follow, return, carry, twist). Fluid is more overshoot, a longer follow and a longer carry; snappy is a dead stop.
func _style_row(style: String, energy: bool = false) -> Dictionary:
	var key: String = style + ("+e" if RenderAnim.fighter_ease and not energy else "")
	if _row_cache.has(key):
		return _row_cache[key]
	var base: Dictionary = AnimData.press.get("styles", {}).get(style, {})
	var ov: Dictionary = AnimData.fighters_cfg.get(pair_key, {}).get("ease", {}).get(style, {}) if (RenderAnim.fighter_ease and not energy) else {}   # energy in reach keeps the global row: its tests and Legal's e09 read it
	var out: Dictionary = base
	if not ov.is_empty():
		out = base.duplicate(true)
		for k in ov:
			if k == "prof":
				var pm: Dictionary = out.get("prof", {}).duplicate()
				pm.merge(ov.prof, true)
				out["prof"] = pm
			else:
				out[k] = ov[k]
	_row_cache[key] = out
	return out


func _press_prof(sp: Dictionary, style: String, args: Dictionary = {}) -> Dictionary:
	var out: Dictionary = sp.duplicate()
	out.merge(_style_row(style, String(args.get("piece", "")).begins_with("strike.bolt_") or String(args.get("piece", "")).begins_with("strike.blast_")).get("prof", {}), true)
	if bool(args.get("cash_in", false)):
		if style != "cash_in":   # the cash-in (RT + B inside a perfect window) has its row's load of 2 ticks and no snap; without the row it is the super row at 2 ticks
			out["load_ticks"] = {"light": 2, "heavy": 2}
			out["snap_ticks"] = 0
	elif args.has("windup"):
		# a held blow winds up for as long as it was held (the sim's or the study's count, in ticks): the whole window is the wind-up
		var wu: int = clampi(int(args.windup), 1, 120)
		out["load_ticks"] = {"light": wu, "heavy": wu}
	var B: Dictionary = AnimData.press.get("beat", {})
	if B.is_empty():
		return out
	if (String(args.get("strength", "")) == "bolt" or String(args.get("piece", "")).begins_with("strike.bolt_")) and B.has("bolt_recover_add"):
		out["recover_ticks"] = int(out.get("recover_ticks", 7)) + int(B.bolt_recover_add)   # a bolt's return is longer: the contact solve lets the arm go as it comes home, not while it is still stretched
	if style == "speed" and B.has("plain_light") and (bool(args.get("plain", false)) or (RenderAnim.plain_pin and String(args.get("strength", "")) == "light" and not bool(args.get("flurry", false)) and int(args.get("k", 1)) <= 1 and int(args.get("burst", 0)) == 0 and bool(args.get("brawl", false)))):
		out["ci_pin"] = int(B.plain_light.get("pin_ticks", 6))   # the hand stays set on him (riding his reaction) while the body follows through: not a frozen pose
	if style == "tech" and args.has("grade"):
		var g: Dictionary = B.get("grade", {}).get(String(args.grade), {})
		if g.has("hold_ticks"):
			out["hold_ticks"] = int(g.hold_ticks)
	if bool(args.get("closing", false)) or bool(args.get("ender", false)):
		out["hold_ticks"] = maxi(int(out.get("hold_ticks", 0)), int(B.get("closing", {}).get("hold_ticks", 0)))
	if style == "heavy" and args.has("charge"):
		var lm: float = float(B.get("charge", {}).get("load_min", 1.0))
		var lt: Dictionary = (out.get("load_ticks", {}) as Dictionary).duplicate()
		var ck: float = lerpf(lm, 1.0, clampf(float(args.charge), 0.0, 1.0))
		for key in lt:
			lt[key] = maxi(1, roundi(float(lt[key]) * ck))
		out["load_ticks"] = lt
	return out


## A new blow of a styled string: what the last blow ended on is kept to blend out of (a blow with `carry`).
func _press_track(blow_id: int, T: float) -> void:
	if _pr_blow == blow_id:
		return
	_pc_ok = T - _pr_T <= 0.05 and _pr_q.size() == AnimRig.N
	if _pc_ok:
		_pc_q = _pr_q.duplicate()
		_pc_hips = _pr_hips
		_pc_curl = _pr_curl
	_pr_blow = blow_id


## The wind-up the sim named for this blow (the cue `windup` start: `dur` live ticks, `n` the landing tick): the cue's duration when its landing is this blow's, else 0. Only for a brawl's wound blows
## (a medium's 12 ticks, a heavy's 28, the launcher's 14), whose beats carry no `windup` of their own.
func _cue_windup(tc: float, args: Dictionary, style: String) -> int:
	if not RenderAnim.second_pass() or not bool(args.get("brawl", false)) or args.has("windup") or not ["medium", "super", "heavy"].has(style):
		return 0
	if String(windup_cue.get("text", "")) != "start":
		return 0
	var land_t: float = float(windup_cue.T) + float(int(windup_cue.n) - int(windup_cue.get("tick", 0))) * DT
	if absf(land_t - tc) > 4.0 * DT:
		return 0   # another blow's (a hit-stop in between shifts a real landing a little: 4 ticks of tolerance)
	return clampi(int(roundf(float(windup_cue.dur))), 4, 100)


## The brawl's charged stick (docs/animation/brawl-charged-release.md). Render only; the sim is read, never written.
##
## While the stick is held past its dwell the director is still holding the QUICK piece's beat; it picks the charged piece only at the release. A fighter with one charged piece a direction can be shown it already: its
## chamber is drawn over the held blow, loading by the heavy's own hold row on the charge's clock, over `charge_plant.in_ticks`. With two or more (the reference pool) the render cannot know which, and nothing changes.
func _stick_charged_ks(f, dir: int) -> String:
	if pair_key == "" or dir < 1 or dir >= DirStick.NAMES.size():
		return ""
	var pool = DirRecipe.rec().get("pools", {}).get(String(f.id).to_lower(), {}).get("stick.charged." + DirStick.NAMES[dir])
	if not (pool is Array) or (pool as Array).size() != 1:
		return ""
	var id: String = AnimData.resolve_strike(pair_key, String(pool[0].get("id", "")))
	return id if AnimData.keysets.has(id) else ""


func _stick_hold_layer(S: SimState, f, dt: float) -> void:
	var ex = S.dirS.ex
	var handed: bool = ex != null and _pin_n == int(ex.n) and _pin_kind == "stick"   # a planted charge this brawl took in: it is charged already, through its short wind-up too
	var st: int = DirStick._g(f, DirStick.ST_ON)
	var on: bool = RenderAnim.brawl_charge and DirStick.on() and (st == 2 or (handed and st == 1 and f.input != null and f.input.rsHeld)) and not DirBrawl.inPlace(f)
	if on:
		if handed:
			_held_side = _pin_side
			_sh_w = 1.0
		_sh_ks = _stick_charged_ks(f, DirStick._g(f, DirStick.ST_DIR))
		on = _sh_ks != ""
	if not on:
		_sh_w = 0.0   # let go: the released blow starts from this same chamber, so nothing is eased away
		return
	var C: Dictionary = AnimData.agency.get("charge_plant", {})
	_sh_w = move_toward(_sh_w, 1.0, dt * 60.0 / maxf(float(C.get("in_ticks", 6)), 6.0))
	if _sh_w <= 0.001:
		return
	# where the planted charge has its own sequence for this direction (the Protagonist's toward stick), the brawl's hold draws that too: the piece's own chamber is an arm already stretched out
	var dir: int = DirStick._g(f, DirStick.ST_DIR)
	var seq: String = _snap_id(C.get("stick", {}).get(DirStick.NAMES[dir], {}))
	if AnimData.entries.has(seq):
		var k: float = smoothstep(float(C.get("load_from", 14)), float(C.get("load_to", 44)), float(DirStick.heldFor(S, f)))
		_soft_mix(AnimData.entries[seq].phases, [k], smoothstep(0.0, 1.0, _sh_w), SN_LOADED_ARM, _held_side)
		return
	var ks: Dictionary = AnimData.keysets[_sh_ks]
	var base_q: Array[Quaternion] = q.duplicate()
	var base_h: Vector3 = hips
	var base_c: Vector2 = curl
	_set_pose(AnimData.pose(String(ks["keys"][0]["pose"]), _held_side))   # the side the held beat is drawn on: the released blow is thrown with the same hand
	var row: Dictionary = AnimData.press.get("styles", {}).get("heavy", {})
	if row.has("hold"):
		var was: float = hold_coil
		_hold_coil(row.hold, float(DirStick.heldFor(S, f)), 200.0, -1.0, S.T, float(ks.get("hold_w", 1.0)))
		hold_coil = was
	var w: float = smoothstep(0.0, 1.0, _sh_w)
	if w < 0.999:
		for i in range(AnimRig.N):
			q[i] = base_q[i].slerp(q[i], w)
		hips = base_h.lerp(hips, w)
		curl = base_c.lerp(curl, w)


## A blow of his landed on this tick (a damage event with him as the attacker).
func on_landed(tick: int) -> void:
	if not _rl.is_empty() and tick - int(_rl.tick) <= 6:
		_rl.hit = tick


## A blow that sends or knocks the rival away ends the brawl on the tick it lands (a launcher; a charged stick release; a charged heavy, drawn only with ender_heavy): the exchange is gone before the strike layer has drawn the contact key
## even once, so the body stood a tick short of it through the hit-stop and eased back. When that happens to a blow that landed, its contact is drawn from the damage tick, then its follow-through and its
## return, with the strike's own timings, as the strike layer would have, and the contact solve puts the striking limb on him where he was hit.
func _landed_layer(S: SimState, f, T: float) -> void:
	var st: String = f.state
	var wanted: bool = RenderAnim.ender_contact or (RenderAnim.brawl_charge and bool(_rl.charged))
	# `tc`: the blow has to have been due. A hit of the blow before can mark the next one's wind-up, which has not landed
	if not wanted or bool(_rl.drawn) or int(_rl.hit) < 0 or float(_rl.tc) > T + 2.0 * DT or st == "launched" or st == "down" or st == "dropped" or f.rush != null or not AnimData.keysets.has(String(_rl.ks)):
		_rl = {}
		return
	var dtc: float = maxf(T - float(_rl.tc), 0.0)
	var H: float = float(_rl.H)
	var Fw: float = float(_rl.F)
	var R: float = float(_rl.R)
	if dtc >= Fw + R:
		_rl = {}
		return
	var ks: Dictionary = AnimData.keysets[String(_rl.ks)]
	var pk_id: String = String(ks["keys"][1]["pose"])
	var pf_id: String = String(ks["keys"][2]["pose"])
	var side_now: bool = bool(_rl.side)
	var limb_now: String = String(_rl.limb)
	var limb2_now: String = String(_rl.limb2)
	var target_now: String = String(_rl.target)
	var rise: bool = false       # the rising strike: its hand is solved onto him on the hit and let go as the arm carries on up
	var drawn_launcher: bool = false   # the hit is drawn for a launcher (rising strike, kick or knee): its striking part is aimed at the spark
	var reach_him: float = 1.0
	# a launcher that ends the brawl reads as a rising strike landing, whatever piece was thrown (aimed down it keeps its own)
	if RenderAnim.ender_contact and bool(_rl.launcher) and not bool(_rl.charged) and int(_rl.aim) != 3:
		drawn_launcher = true
		var kind: String = limb_now.get_slice("_", 0)
		if kind == "foot":
			var kid: String = String(ENDER_KICK.get(pair_key, ""))
			if AnimData.keysets.has(kid):
				var kk: Dictionary = AnimData.keysets[kid]
				pk_id = String(kk["keys"][1]["pose"])
				pf_id = String(kk["keys"][2]["pose"])
				limb_now = String(kk.get("limb", "foot_r"))
				limb2_now = ""
				target_now = String(kk.get("target", "gut"))
		elif kind != "knee":
			var sid: String = String(ENDER_RISE.get(pair_key, ""))
			if AnimData.entries.has(sid):
				pk_id = String(AnimData.entries[sid].phases[0].pose)
				pf_id = String(AnimData.entries[sid].phases[1].pose)
				side_now = vface < 0.0   # the striking arm on the camera's side whichever way he faces: the hit frame is held, and a far arm is hidden by the two bodies
				limb_now = "hand_r"
				limb2_now = ""
				target_now = "gut"   # the blow's spark is at his waist (SimDamage): the hand starts the rise there
				rise = true
	# what is drawn, for the checks: the striking part with its side, and the region it is for
	_rl["shown"] = limb_now.substr(0, limb_now.length() - 1) + ("l" if limb_now.ends_with("r") else "r") if side_now and limb_now.contains("_") else limb_now
	_rl["shown_target"] = target_now
	_rl["rise"] = rise
	if rise:
		Fw = maxf(Fw, float(RISE_OVER + RISE_HOLD) * DT)
		if dtc >= Fw + R:
			_rl = {}
			return
	var pk: AnimPose = AnimData.pose(pk_id, side_now)
	var pf: AnimPose = AnimData.pose(pf_id, side_now)
	var base_q: Array[Quaternion] = q.duplicate()
	var base_h: Vector3 = hips
	var base_c: Vector2 = curl
	if dtc < Fw:
		_set_pose(pk)
		var u: float = clampf((dtc - H) / maxf(Fw - H, DT), 0.0, 1.0)
		var w3: float = _ease_out_back(u, float(_rl.over))
		if rise:
			if not _rl.has("t_hit"):
				_rl["t_hit"] = T
			if not _rl.has("go") and T > float(_rl.t_hit) + 0.0001:
				_rl["go"] = S.tick
			u = clampf(float(S.tick - int(_rl.go) + 1) / float(RISE_OVER), 0.0, 1.0) if _rl.has("go") else 0.0
			w3 = u * u * (3.0 - 2.0 * u)
			reach_him = 1.0 - w3   # the hand leaves the spark as it goes up
		AnimPose.mix(q, pf.q, w3)
		hips = pk.hips.lerp(pf.hips, w3)
		curl = pk.curl.lerp(pf.curl, w3)
	else:
		_set_pose(pf)
		var u4: float = clampf((dtc - Fw) / maxf(R, DT), 0.0, 1.0)
		var w4: float = u4 * u4 * (3.0 - 2.0 * u4)
		for i in range(AnimRig.N):
			q[i] = q[i].slerp(base_q[i], w4)
		hips = pf.hips.lerp(base_h, w4)
		curl = pf.curl.lerp(base_c, w4)
	_blow_snap = dtc <= 2.0 * DT   # the step into the contact is the blow: inertialisation must not smooth it away
	if RenderAnim.brawl_aim:
		var H2: float = H + (Fw - H) * 0.5
		var cw: float = 1.0 if dtc < H2 else 1.0 - smoothstep(H2, Fw + R * 0.4, dtc)
		if float(_rl.ci_end) >= 0.0:
			cw = 1.0 - smoothstep(H, maxf(H + DT, float(_rl.ci_end) * DT), dtc)
		if cw > 0.001:
			_ci_w = cw * reach_him
			_ci_wb = cw
			_ci_limb = limb_now
			_ci_limb2 = limb2_now
			_ci_target = target_now
			_ci_side = side_now
			_ci_step = float(_rl.step)
			_ci_step_k = float(_rl.step_k)
			_ci_opp = _rl.opp   # (the body itself: a slot number goes stale when a felled body is carried to a flight slot)
			_ci_tc = float(_rl.tc)
			_ci_dmg = float(_rl.dmg)
			_ci_landed = true
			_ci_back = not bool(_rl.charged)
			if drawn_launcher:
				if not _rl.has("spark"):
					_rl["spark"] = Vector2(SimWrap.sdx(f.x, _ci_opp.x) * vface, (_ci_opp.y - f.y) + SimDamage.SPARK_UP)
				_ci_at_spark = true
				_ci_spark = _rl.spark
	debug["landed_draws"] = int(debug.get("landed_draws", 0)) + 1


## A wound blow held past its landing tick. The sim waits with the blow after its wind-up while the button is down (the tap rule's wait; the heavy's charge from tick 32, full at 44, by itself at 70) and its read
## `DirBrawl.winding` says `left` -1 while it does. The beat's own contact tick passes meanwhile: without this the body threw the blow at its 28th tick, stood idle through the charge and threw a second, four ticks
## long, at the release. Here it keeps the chamber of the blow it was winding and the style's `hold` row loads it (sinking, the shoulders winding, a shudder at the flash); the release is the sim's next beat, four
## ticks long, which the carry blends out of this pose. Returns true when it drew the body.
func _held_layer(S: SimState, f, T: float) -> bool:
	if not RenderAnim.second_pass() or _held_ks == "" or not AnimData.keysets.has(_held_ks):
		return false
	var wnd: Dictionary = DirBrawl.winding(S, f)
	if wnd.is_empty() or int(wnd.get("left", 0)) >= 0:
		return false
	var row: Dictionary = AnimData.press.get("styles", {}).get(_held_style, {})
	var ks: Dictionary = AnimData.keysets[_held_ks]
	_set_pose(AnimData.pose(String(ks["keys"][0]["pose"]), _held_side))
	_set_lag(0.3)
	if row.has("hold"):
		hold_coil = 0.0
		_hold_coil(row.hold, float(wnd.get("n", 0)), 200.0, -1.0, T, float(ks.get("hold_w", 1.0)))
	press = {"style": _held_style, "phase": "hold", "blow": _pr_blow, "ordinal": 0, "ticks_to_contact": -1, "limb": String(ks.get("limb", "hand_r")), "bone": "hand_r", "side": _held_side, "smear": false, "ghosts": 0, "weight": 1.0, "squash": hold_coil, "stretch": 0.0, "twist": 0.0, "dx": 0.0, "held": true, "charge": float(wnd.get("charge", 0.0))}
	if _pr_q.size() != AnimRig.N:
		_pr_q.resize(AnimRig.N)
	for i in range(AnimRig.N):
		_pr_q[i] = q[i]
	_pr_hips = hips
	_pr_curl = curl
	_pr_T = T
	return true


## The heavy's held charge (Game Design, brawl-second-pass section 3: B still down at 32 ticks keeps charging, full at 44, by itself at 70; Orb's test "can I move my character when the opponent is charging up an
## attack?"): a wind-up that runs longer than the style's `hold.from` ticks (the blow's own window is the whole hold) keeps loading: after `from` the body sinks toward the squash pose and leans back a little more
## every tick up to `to` ticks, whatever the key set's own squash (the tier's pieces draw their tell in the chamber alone). No light: the flash is VFX's. Gone as the blow lands.
func _hold_coil(row: Dictionary, elapsed: float, span: float, dtc: float, t_now: float, kw: float = 1.0) -> void:
	var from: float = float(row.get("from", 28.0))
	if span <= from + 2.0 or elapsed <= from:
		return
	var k: float = smoothstep(from, float(row.get("to", 70.0)), elapsed) * (1.0 - smoothstep(-3.0 * DT, 0.0, dtc))
	if k <= 0.001:
		return
	var sp: Dictionary = AnimData.press.get("squash_pose", {})
	var pid: String = String(row.get("pose", {}).get(pair_key, ""))   # the hold's own body (a held Y's and a held B's differ); else the style's squash pose
	if pid == "" or not AnimData.pose_exists(pid):
		pid = String(sp.get("by_fighter", {}).get(pair_key, sp.get("default", "brace")))
	if not AnimData.pose_exists(pid):
		return
	var ix: Dictionary = AnimRig.index
	var s: float = k * float(row.get("squash", 0.5)) * kw   # `kw`: the key set's own share of the coil (data `hold_w`: a stick charge keeps the body of its direction)
	var spp: AnimPose = AnimData.pose(pid)
	for bn in sp.get("bones", []):
		var bi: int = ix[String(bn)]
		_press_slerp(bi, spp.q[bi], s)
	hips.y = minf(hips.y, lerpf(hips.y, spp.hips.y, s))
	var lean: float = float(row.get("lean_back", 0.12)) * k * kw
	q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 0, 1), lean * 0.5)
	q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), lean * 0.5)
	q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), -lean * 0.5)
	hold_coil = k
	# the strain of a held blow (data `hold.tremor`, homework 4b: a held medium and a held heavy must not read as a tap that is only slower): the body shakes with what it holds, more the longer
	# it is held, a unit or less
	var tb: float = deg_to_rad(float(row.get("twist_back", 0.0))) * k * kw * (-1.0 if not _held_side else 1.0)   # the shoulders wind back the way the blow will come from
	if tb != 0.0:
		q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 1, 0), tb * 0.4)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 1, 0), tb * 0.6)
	var tr: float = float(row.get("tremor", 0.0)) * k * (0.5 if RenderAnim.reduced_motion else 1.0)
	if tr > 0.0:
		hips.x += tr * sin(elapsed * 1.9)
		hips.y += 0.7 * tr * sin(elapsed * 2.7 + 1.0)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 1, 0), 0.03 * tr * sin(elapsed * 2.3 + 2.0))
	if charge_full_t >= 0.0 and t_now >= charge_full_t:
		var tt: float = (t_now - charge_full_t) * 60.0
		hips.x += 0.35 * sin(tt * 2.3)   # at full the body shudders, a third of a unit and no more: it is holding something in; the flash itself is VFX's
		hips.y += 0.25 * sin(tt * 3.1 + 1.0)


## What a run of blows adds to the body (the nine cells' look audit, numbers 4 and 7; data on the style rows, drawn after the contact-frame check like the dig-in):
## `press_run` (the mash presses): a forward lean that grows with each blow of a run (gaps of `gap` ticks or less), `deg_per_blow` to `max_deg`, with a dip of the head, so a mashed X or Y is pressure and not
## six taps; it fades over 10 ticks after the last blow's contact. `march` (a mashed heavy advances): a heavy that follows another within `gap` ticks takes a footfall, `step` units forward and a dip of the legs
## by `dip` of the squash pose at the contact, for `dip_ticks` (the dust is VFX's: `press.march` is set on the contact).
func _run_layers(strikes: Array, best: int, gaps: Array, prow: Dictionary, dtc: float, ul: float, blow_id: int, tc: float, piece: String) -> void:
	press_lean = 0.0
	press_bob = 0.0
	march_w = 0.0
	# the contact of the blow before this one (a heavy's own blows are far apart: the exchange keeps one beat at a time, so his own memory holds it)
	if blow_id != _mr_blow:
		_mr_prev_tc = _mr_cur_tc
		_mr_blow = blow_id
	_mr_cur_tc = tc
	var ix: Dictionary = AnimRig.index
	var pr: Dictionary = prow.get("press_run", {})
	if not pr.is_empty() and RenderAnim.mash_press and best < gaps.size() and not piece.begins_with("strike.bolt_") and not piece.begins_with("strike.blast_"):   # energy in reach keeps the heads a hand's width apart (Legal e09)
		var gmax: float = float(pr.get("gap", 10.0))
		var n: int = 1
		var k: int = best
		while k > 0 and float(gaps[k]) <= gmax:
			n += 1
			k -= 1
		var deg: float = minf(float(pr.get("max_deg", 10.0)), float(pr.get("deg_per_blow", 2.0)) * float(n - 1))
		if deg > 0.01:
			var env: float = smoothstep(0.0, 0.8, ul)
			if dtc > 0.0:
				env *= 1.0 - smoothstep(0.0, 10.0 * DT, dtc)
			var ang: float = deg_to_rad(deg) * env
			q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 0, 1), -ang * 0.5)
			q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), -ang * 0.5)
			q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), ang * 0.4)
			press_lean = ang
			# the run's beat (data `press_run.bob`, homework 4: the three styles of a button must read apart): the pelvis dips on each blow of a run and comes back between, so a mashed button has a rhythm a tapped one has not
			var bob: float = float(pr.get("bob", 0.0))
			if bob > 0.0 and n >= 2:
				var bw: float = smoothstep(-3.0 * DT, 0.0, dtc) * (1.0 - smoothstep(0.0, 5.0 * DT, dtc))
				hips.y -= bob * bw * env
				press_bob = bob * bw * env
	# energy in reach keeps the heads a hand's width apart (Legal e09): the standing stance leans the head forward (11 units ahead of the pelvis against 4 in the hover), so a bolt or a blast sits the shoulders back by
	# `energy_back.deg` (data press_styles.json), in over the blow and out over `out` ticks, with the head level
	var eb: Dictionary = AnimData.press.get("energy_back", {})
	if not eb.is_empty() and RenderAnim.mash_press and (piece.begins_with("strike.bolt_") or piece.begins_with("strike.blast_")):
		var env_e: float = smoothstep(0.0, 0.8, ul)
		if dtc > 0.0:
			env_e *= 1.0 - smoothstep(0.0, float(eb.get("out", 8)) * DT, dtc)
		var ang_e: float = deg_to_rad(float(eb.get("deg", 0.0))) * env_e
		_pr_dx -= float(eb.get("root", 0.0)) * env_e
		if ang_e > 0.0001:
			q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 0, 1), ang_e * 0.5)
			q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), ang_e * 0.5)
			q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), -ang_e * 0.4)
	var mr: Dictionary = prow.get("march", {})
	if not mr.is_empty() and RenderAnim.march and _mr_prev_tc >= 0.0 and tc - _mr_prev_tc <= float(mr.get("gap", 140.0)) * DT and tc > _mr_prev_tc:
		var pulse: float = smoothstep(-2.0 * DT, 0.0, dtc) * (1.0 - smoothstep(0.0, float(mr.get("dip_ticks", 5)) * DT, dtc))
		var fwd: float = smoothstep(-8.0 * DT, 0.0, dtc) * (1.0 - smoothstep(0.0, 12.0 * DT, dtc))
		_pr_dx += float(mr.get("step", 5.0)) * fwd
		var sp: Dictionary = AnimData.press.get("squash_pose", {})
		var pid: String = String(sp.get("by_fighter", {}).get(pair_key, sp.get("default", "brace")))
		if pulse > 0.001 and AnimData.pose_exists(pid):
			var spp: AnimPose = AnimData.pose(pid)
			var w: float = float(mr.get("dip", 0.3)) * pulse
			for bn in sp.get("bones", []):
				var bi: int = ix[String(bn)]
				_press_slerp(bi, spp.q[bi], w)
			hips.y = minf(hips.y, lerpf(hips.y, spp.hips.y, w))
		march_w = pulse
		if pulse > 0.5 and not press.is_empty():
			press["march"] = true


## The held X digs in (data `styles.burst.dig`; the nine cells' look audit, number 2): through a burst's stream the legs and the pelvis keep the set pose, wide, low and planted, and only the arms and the shoulders
## move, so a held X is a different body from a mashed one. In from a few ticks before the first blow of the stream, out over a few after the last; a blow of the foot or the knee keeps its legs (0 for it).
## Drawn after the contact-frame check and before the contact solve, so the hand still reaches and a blow's key pose is still what the check holds.
func _dig_in(strikes: Array, psts: Array, T: float, limb: String) -> void:
	var brow: Dictionary = AnimData.press.get("styles", {}).get("burst", {})
	var dg: Dictionary = brow.get("dig", {})
	if dg.is_empty() or not RenderAnim.dig_in:
		return
	var t_first: float = 1.0e9
	var t_last: float = -1.0e9
	for n in range(strikes.size()):
		if n < psts.size() and String(psts[n]) == "burst":
			t_first = minf(t_first, float(strikes[n][0]))
			t_last = maxf(t_last, float(strikes[n][0]))
	if t_last < 0.0:
		return
	t_last = maxf(t_last, _held_t)   # Pile-On: the run is still on between blows
	var a: float = t_first - float(dg.get("lead", 6)) * DT
	var w: float = smoothstep(a, a + float(dg.get("in", 3)) * DT, T) * (1.0 - smoothstep(t_last, t_last + float(dg.get("out", 6)) * DT, T)) * float(dg.get("w", 0.8))
	if limb.begins_with("foot") or limb.begins_with("knee"):
		w = 0.0
	if w <= 0.001:
		return
	var pid: String = String(brow.get("set", {}).get("pose", {}).get(pair_key, ""))
	if pid == "" or not AnimData.pose_exists(pid):
		return
	var spp: AnimPose = AnimData.pose(pid)
	for bn in dg.get("bones", []):
		var bi: int = AnimRig.index[String(bn)]
		_press_slerp(bi, spp.q[bi], w)
	hips.y = minf(hips.y, lerpf(hips.y, spp.hips.y, w))
	dig_w = maxf(dig_w, w)


## A held X before its burst begins (Game Design section 3: until 16 ticks a held X is a tap, one light, and then he sets himself for about 10 ticks): the sim creates a burst's blows only as they are due, so there is no
## next beat to key the set on. The set is laid by the brawl's own slots instead: X_LIVE (the live tick of the light press while the button is still down) and BURST_N 0 (no burst yet): a pure read, as
## `DirBrawl.winding` is. It comes in 5 ticks after the press (the light's own follow-through is done) and is gone by 16, where the burst's first blow is already winding. Same pose, same row as `_burst_set`.
func _x_hold_set(S: SimState, f, T: float, strikes: Array = []) -> void:
	var xt: int = -1
	if S.hordeOn:
		# Pile-On's held X waiting for its first flurry blow (DirHorde: H_N 1, H_AT the press's own landing + 1), counted from the press as one on one counts it
		if f.hd == null or DirHorde._tg(f, DirHorde.H_N) != 1 or DirHorde._tg(f, DirHorde.H_AT) == 0:
			return
		xt = S.tick - (DirHorde._tg(f, DirHorde.H_AT) - 1) + int(DirBrawl.cfg().light.contactTicks)
	else:
		if not RenderAnim.second_pass() or not DirBrawl.inBrawl(S, f):
			return
		var x: int = DirBrawl._g(f, DirBrawl.X_LIVE)
		if x <= 0 or DirBrawl._g(f, DirBrawl.BURST_N) != 0:
			return
		xt = DirBrawl._now(S) - x
	var row: Dictionary = AnimData.press.get("styles", {}).get("burst", {}).get("set", {})
	if row.is_empty() or xt < 4 or xt > 17:
		return
	var pid: String = String(row.get("pose", {}).get(pair_key, ""))
	if pid == "" or not AnimData.pose_exists(pid):
		return
	var w: float = smoothstep(4.0, 7.0, float(xt)) * (1.0 - smoothstep(14.0, 17.0, float(xt))) * float(row.get("w", 0.9))
	var near: float = 1.0e9   # the set never draws over a blow: the body is the blow's own key at its contact (a trade or a chain landing inside the set's 12 ticks), faded out 6 to 2 ticks either side of any contact
	for sk in strikes:
		near = minf(near, absf(T - float(sk[0])))
	w *= smoothstep(2.0 * DT, 6.0 * DT, near)
	if w <= 0.001 or w <= burst_set:
		return
	var sp: AnimPose = AnimData.pose(pid)
	AnimPose.mix(q, sp.q, w)
	hips = hips.lerp(sp.hips, w)
	curl = curl.lerp(sp.curl, w)
	burst_set = w


## The burst's set (Game Design, brawl-second-pass section 3: one light at once, then he sets himself for about 10 ticks before the stream, which is the burst's tell): when the next blow of the exchange is 14 ticks
## or more behind a burst blow, the body is mixed toward the fighter's set pose from a few ticks after the blow until a few before the next. `row` is the style's `set` (data/anim/press_styles.json): `pose` by fighter,
## `from` (ticks after the blow it comes in), `to_before` (ticks before the next blow it is gone), `in`, `out`, `w`, `min_gap`. Fills `press.set` for VFX and the tools.
func _burst_set(row: Dictionary, strikes: Array, tc: float, T: float) -> void:
	var nxt: float = 1.0e9
	for n in range(strikes.size()):
		var t2: float = float(strikes[n][0])
		if t2 > tc + 0.0001 and t2 < nxt:
			nxt = t2
	if nxt > 1.0e8 or (nxt - tc) / DT < float(row.get("min_gap", 14)):
		return
	var pid: String = String(row.get("pose", {}).get(pair_key, ""))
	if pid == "" or not AnimData.pose_exists(pid):
		return
	var a: float = tc + float(row.get("from", 4)) * DT
	var b: float = nxt - float(row.get("to_before", 3)) * DT
	var w: float = smoothstep(a, a + float(row.get("in", 2)) * DT, T) * (1.0 - smoothstep(b - float(row.get("out", 3)) * DT, b, T)) * float(row.get("w", 0.9))
	if w <= 0.001:
		return
	var sp: AnimPose = AnimData.pose(pid)
	AnimPose.mix(q, sp.q, w)
	hips = hips.lerp(sp.hips, w)
	curl = curl.lerp(sp.curl, w)
	burst_set = w
	if not press.is_empty():
		press["set"] = w


## The retract, blended: the new blow's wind-up starts from the pose the last blow was in, not from the guard, so the arm that
## struck eases back while the other one comes through.
func _press_carry(row: Dictionary, blow_id: int, tl: float) -> void:
	var span: float = float(row.get("carry_ticks", 5)) * DT
	if not _pc_ok or span <= 0.0 or tl >= span or _pr_blow != blow_id:
		return
	var k: float = smoothstep(0.0, 1.0, maxf(tl, 0.0) / span)
	var tmp: Array[Quaternion] = q.duplicate()
	for i in range(AnimRig.N):
		q[i] = _pc_q[i]
	AnimPose.mix(q, tmp, k)
	hips = _pc_hips.lerp(hips, k)
	curl = _pc_curl.lerp(curl, k)


func _press_slerp(i: int, to: Quaternion, w: float) -> void:
	var qa: Quaternion = q[i]
	if AnimJoints.ik_limits and AnimJoints.is_limb[i] == 1 and absf(qa.dot(to)) <= 0.9:
		q[i] = AnimJoints.slerp_limb(qa, to, w)
	else:
		q[i] = qa.slerp(to, w)


## The body carries a listed blow's weight on after the contact (docs/animation/follow-through.md; data/anim/follow_through.json): it drives `drive` units further forward and sinks `dip` units, peaking
## a third of the way through `ticks` and settling by the end, and it is nothing on the contact tick itself, so the landing is the key's.
func _follow_carry(dtc: float) -> void:
	var rows: Dictionary = AnimData.follow_through.get("pieces", {})
	if not rows.has(_part):
		return
	var r: Dictionary = rows[_part]
	var nt: float = maxf(float(r.get("ticks", 10)), 1.0) * DT
	var t: float = clampf(dtc / nt, 0.0, 1.0)
	var rise: float = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.3, 1.0, t))
	if RenderAnim.carry_solve:
		_pr_carry += float(r.get("drive", 0.0)) * rise
	else:
		_pr_dx += float(r.get("drive", 0.0)) * rise
	hips.y -= float(r.get("dip", 0.0)) * rise


## The body's lead-in to a listed blow (docs/animation/lead-in.md; data/anim/lead_in.json): over the last ticks before the contact the hips, the spine, the legs and the free arm ease toward the contact
## key by the row's weights (the tick before the contact first), and the striking limb stays on its chamber, so the fist or the foot still lands on the contact tick with the body already behind it.
## Without it every bone takes the contact key on that one tick: a pelvis 10 to 40 units ahead and both upper arms turned 50 to 170 degrees in a single frame.
func _lead_in(ksid: String, pk: AnimPose, lb: String, side: bool, dtc: float) -> void:
	var rows: Dictionary = AnimData.lead_in.get("pieces", {})
	if not rows.has(ksid):
		return
	var row: Dictionary = rows[ksid]
	var ws: Array = row.get("weights", AnimData.lead_in.get("weights", []))
	var n: int = roundi(-dtc / DT)   # ticks to the contact
	if n < 1 or n > ws.size():
		return
	var w: float = float(ws[n - 1])
	var wa: Array = row.get("arm", AnimData.lead_in.get("arm", ws))   # the free arm's own weights: it moves nothing else, so it can lead further than the hips
	var w_arm: float = float(wa[n - 1]) if n <= wa.size() else 0.0
	var wl_l: Array = row.get("legs", AnimData.lead_in.get("legs", ws))   # the legs' own weights: a planted leg straightening early reads as a knee turned in
	var w_leg: float = float(wl_l[n - 1]) if n <= wl_l.size() else 0.0
	var sfx: String = "_l" if side else "_r"
	var legs: bool = lb.begins_with("foot") or lb.begins_with("knee") or lb.begins_with("shin")
	var head: bool = lb.begins_with("head")
	for i in range(AnimRig.N):
		var bn: String = String(AnimRig.BONES[i][0])
		var arm: bool = bn.begins_with("clavicle") or bn.begins_with("upper_arm") or bn.begins_with("forearm") or bn.begins_with("hand") or bn.begins_with("fingers")
		if head:
			if bn == "neck" or bn == "head":
				continue
		elif bn.ends_with(sfx):
			if legs:
				if bn.begins_with("thigh") or bn.begins_with("shin") or bn.begins_with("foot"):
					continue
			elif arm:
				continue
		var leg: bool = bn.begins_with("thigh") or bn.begins_with("shin") or bn.begins_with("foot")
		_press_slerp(i, pk.q[i], w_arm if arm else (w_leg if leg else w))
	# the pelvis may sink into the blow ahead of the contact but never rises before it (a heave's tell, a planted foot)
	var h: Vector3 = hips.lerp(pk.hips, w)
	hips = Vector3(h.x, minf(hips.y, h.y), h.z)


## Combat's rule for a medium thrown on Y's 12-tick wind-up (data/anim/medium_wind.json): the rule's numbers for this key set, or {} when the blow is not a medium, plays a long wind-up (a held Y, 15 ticks or more:
## the full coil) or the key set has no rule (a held-only one, or not a medium).
func _medium_rule(pstyle: String, ksid: String, bargs: Dictionary) -> Dictionary:
	if pstyle != "medium" or not RenderAnim.medium_wind or int(bargs.get("windup", 0)) > 14:
		return {}
	var w: String = String(AnimData.medium_wind.get("sets", {}).get(ksid, ""))
	if w == "":
		return {}
	return AnimData.medium_wind.get("rules", {}).get(w, {})


## The body of a styled blow on top of its key poses, all inside the joints' range (the squash is a blend of two valid poses, the
## stretch and the twist are a few hundredths of a radian on the spine, which has no limit of its own, and the limb pass
## runs after): the wind-up squashes (legs, pelvis and spine toward the squash pose, a lean back), the release stretches (the spine
## extends, the hips rise, the body is drawn ahead for a few ticks: the smear frame is the tick before contact), a mashed blow twists
## the loose body toward the striking side. Fills `press` for VFX.
func _press_body(row: Dictionary, style: String, ul: float, dtc: float, sn: float, hold: float, F: float, bw: float, ks: Dictionary, side: bool, blow_id: int, nth: int, tc: float, T: float) -> void:
	var ix: Dictionary = AnimRig.index
	var wsc: float = clampf(0.55 + 0.45 * bw, 0.4, 1.0)
	var s: float = 0.0
	var sq: float = float(row.get("squash", 0.0))
	if _cash_in_now:
		sq = 0.0   # an instant heavy has no tell to sink into: it is thrown from where he stands
	if sq > 0.0:
		s = smoothstep(0.0, 0.85, ul) * (1.0 - smoothstep(-3.0 * DT, 0.0, dtc))   # gone on the contact tick: the key pose is the blow
		var swk: float = float(ks.get("squash_w", 1.0))   # a key set may carry its own squash (data `squash_w`): the drive's tell is drawn in its chamber, not a crouch
		var sbd: Dictionary = row.get("squash_by_drive", {})
		if sbd.has(String(ks.get("drive", ""))):
			swk = float(sbd[String(ks.drive)])   # the style's own sink by the piece's drive (the heavy's tell sinks at fight size: a step, a turn or an unwind 0.55, a fall rises and does not sink)
		s *= sq * wsc * swk
		if s > 0.001:
			var sp: Dictionary = AnimData.press.get("squash_pose", {})
			var pid: String = String(row.get("squash_pose", {}).get(pair_key, sp.get("by_fighter", {}).get(pair_key, sp.get("default", "brace"))))   # a style's own sink pose (data `squash_pose` on the row: the heavy's tell sinks to the coil's depth)
			if AnimData.pose_exists(pid):
				var spp: AnimPose = AnimData.pose(pid)
				for bn in sp.get("bones", []):
					var bi: int = ix[String(bn)]
					_press_slerp(bi, spp.q[bi], s)
				hips.y = minf(hips.y, lerpf(hips.y, spp.hips.y, s))
			var lean: float = float(row.get("lean_back", 0.0)) * s
			q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 0, 1), lean * 0.5)
			q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), lean * 0.5)
			q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), -lean * 0.5)
			_pr_dx -= float(row.get("back", 0.0)) * s
	var st: Dictionary = row.get("stretch", {})
	var e: float = 0.0
	var smear_t: float = float(st.get("smear_ticks", 0)) * DT
	var st_t: float = float(st.get("ticks", 3)) * DT
	var smear: bool = false
	if float(st.get("spine", 0.0)) > 0.0 or float(st.get("lead", 0.0)) > 0.0 or float(st.get("rise", 0.0)) > 0.0:
		if dtc < -smear_t - 0.0001:
			e = smoothstep(-(smear_t + 2.0 * DT), -smear_t, dtc)
		elif dtc < 0.0001:
			e = 1.0
			smear = smear_t > 0.0 and dtc < -0.0001
		else:
			e = 1.0 - smoothstep(0.0, st_t, dtc)
		e *= wsc
		if e > 0.001:
			var ext: float = float(st.get("spine", 0.0)) * e
			q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 0, 1), -ext * 0.5)
			q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), -ext * 0.5)
			q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), ext * 0.4)
			hips.y += float(st.get("rise", 0.0)) * e
			_pr_dx += float(st.get("lead", 0.0)) * e
	if RenderAnim.follow_through and dtc >= 0.0:
		_follow_carry(dtc)
	var tw: float = float(row.get("twist", 0.0))
	var twk: float = 0.0
	if tw > 0.0:
		var tw_t: float = float(row.get("twist_ticks", 6)) * DT
		twk = smoothstep(-3.0 * DT, 0.0, dtc) if dtc < 0.0 else 1.0 - smoothstep(0.0, tw_t, dtc)
		var ang: float = tw * twk * (1.0 if side else -1.0)
		q[ix["spine_1"]] = q[ix["spine_1"]] * Quaternion(Vector3(0, 1, 0), ang * 0.5)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 1, 0), ang * 0.5)
		q[ix["pelvis"]] = q[ix["pelvis"]] * Quaternion(Vector3(0, 1, 0), -ang * 0.3)
	var phase: String = "load"
	if dtc >= 0.0001:
		phase = "contact" if dtc < 1.5 * DT else ("hold" if dtc < hold else ("follow" if dtc < F else "return"))
	elif smear:
		phase = "smear"
	elif dtc >= -sn - 0.0001:
		phase = "release"
	var limb: String = String(ks.get("limb", "hand_r"))
	if side and limb.contains("_"):
		limb = limb.substr(0, limb.length() - 1) + ("l" if limb.ends_with("r") else "r")
	var bone: String = limb.replace("elbow", "forearm").replace("knee", "shin")
	if not ix.has(bone):
		bone = "hand_r"
	press = {"style": "super" if style == "cash_in" else style, "phase": phase, "blow": blow_id, "ordinal": nth, "ticks_to_contact": roundi((tc - T) / DT), "limb": limb, "bone": bone, "side": side, "smear": smear, "ghosts": int(row.get("ghosts", 0)), "weight": bw, "squash": s, "stretch": e, "twist": twk, "dx": _pr_dx}
	if _pr_q.size() != AnimRig.N:
		_pr_q.resize(AnimRig.N)
	for i in range(AnimRig.N):
		_pr_q[i] = q[i]
	_pr_hips = hips
	_pr_curl = curl
	_pr_T = T


## What VFX reads (after a solve, while `press` is not empty and for a moment after): the afterimages are `press_pose(k)`, the pose k
## solves back (0 is the newest), and the smear wedge runs along `press_path` (the striking limb's tip at each of those solves).
func _press_record(T: float, f = null, tick: int = -1) -> void:
	if not press.is_empty() or not zip.is_empty() or (RenderAnim.rush_ring and (_rushing or (f != null and f.rush != null))):   # (a lunge or a rush keeps its poses too: VFX's copies along the path are real poses, not only during a styled blow)
		var snap: Array[Quaternion] = q.duplicate()
		var wp := Vector2.ZERO
		if f != null:
			wp = Vector2(f.x, f.y)
		press_ring.append({"T": T, "tick": tick, "q": snap, "hips": hips, "curl": curl, "root_off": root_off, "pos": wp, "vface": vface})
		press_path.append({"T": T, "tip": socket(String(press.get("bone", zip.get("bone", "hand_r"))))})
		if not zip.is_empty():
			zip_path.append({"T": T, "x": wp.x, "y": wp.y, "phase": String(zip.get("phase", ""))})
	while press_ring.size() > 12 or (not press_ring.is_empty() and T - float(press_ring[0].T) > 0.4):
		press_ring.pop_front()
	while press_path.size() > 12 or (not press_path.is_empty() and T - float(press_path[0].T) > 0.4):
		press_path.pop_front()
	while zip_path.size() > 24 or (not zip_path.is_empty() and T - float(zip_path[0].T) > 0.8):
		zip_path.pop_front()


## The pose `back` solves ago ({T, q, hips, root_off}), newest 0; {} when there is none.
func press_pose(back: int) -> Dictionary:
	var n: int = press_ring.size()
	return press_ring[n - 1 - back] if back >= 0 and back < n else {}


## The defensive and clash beats of the exchange (the sim's own: wind, slip, dodge, guardBreak, clashWave). Each is a short
## eased pose layer on the fighter it happens to, timed from the beat; a blow's own parts go over the top of them.
func _beat_layers(ex, role: String, t0: float, T: float) -> void:
	for b in ex.beats:
		var bt: float = t0 + b.t
		if T < bt - 0.2 or T > bt + 0.7:
			if b.op != "wind":
				continue
		match b.op:
			"wind":
				# the wind-up window: from the beat to the parryable blow that follows it
				var te: float = -1.0
				for b2 in ex.beats:
					if b2.op == "strike" and String(b2.args.a) == "A" and b2.t > b.t:
						te = t0 + b2.t
						break
				if te < 0.0 or T < bt or T > te + 0.4:
					continue
				var ready: float = smoothstep(bt, bt + 0.1, T) * (1.0 - smoothstep(te - 0.02, te + 0.1, T))
				if ready > 0.001 and not ex.cancel and role == "D":
					_mix_pose(AnimData.pose("def.parry_ready"), ready * 0.85)
				if ex.cancel:
					# parried: the defender sweeps the blow aside, the attacker is turned off line
					var pw: float = smoothstep(te - 0.02, te + 0.03, T) * (1.0 - smoothstep(te + 0.12, te + 0.3, T))
					if pw > 0.001:
						_mix_pose(AnimData.pose("def.parry" if role == "D" else "react.rebuff"), pw)
			"slip":
				if role == "D":
					_window_pose("def.slip", T - bt, 0.05, 0.15, 0.35)
			"dodge":
				if role == "D":
					var dargs: Dictionary = b.args if b.args is Dictionary else {}   # a dodge beat can carry no args (the spaced profile): the plain dodge
					if String(dargs.get("side", "")) == "cross":
						# the step-around: up and over the attacker, then down behind him (two moves, a few ticks each)
						var leg: float = float(dargs.get("dur", 0.15)) * 0.5
						var tau: float = T - bt
						if tau >= -0.02 and tau < 2.0 * leg + 0.2:
							_skip_inertia = true   # the two moves are a few ticks each: the pose pulses must show, not be smoothed away
						if tau >= 0.0 and tau < leg + 0.05:
							_mix_pose(AnimData.pose("def.hop"), smoothstep(0.0, 0.025, tau) * (1.0 - smoothstep(leg - 0.04, leg + 0.04, tau)))
						if tau >= leg - 0.05 and tau < 2.0 * leg + 0.2:
							_mix_pose(AnimData.pose("def.drop"), smoothstep(leg - 0.04, leg + 0.03, tau) * (1.0 - smoothstep(2.0 * leg - 0.02, 2.0 * leg + 0.15, tau)))
					else:
						_window_pose("def.blink_in", T - bt, 0.04, 0.12, 0.3)
			"guardBreak":
				if role == "D":
					_window_pose("def.guard_break", T - bt, 0.05, 0.25, 0.5)
			"clashWave":
				_window_pose("clash.push", T - bt, 0.05, 0.2, 0.4)


## The braced stop at the end of a rush (a lunge or a zip that ends at a blow or a stop; docs/animation/rush-brace.md; data/anim/agency.json `rush_brace`): the legs, the pelvis and the lower back go to the fighter's own braced pose
## on the arrival tick (`enter_ticks`, 1: a sharp stop), hold for `hold_ticks` under the blow's own contact, and let go over `exit_ticks`. The arms stay as they are: the blow's own limb is the contact solve's. `end` is the rush's
## last tick, `dur` its length (a rush shorter than `min_ticks` is not a travel to brace from). `brace` is what VFX reads (Land's burst): `on`, `w`, `end` (the rush's end, seconds) and `tick` (the sim tick of the arrival, -1 until it has come). Render only.
var brace: Dictionary = {}
func _brace_layer(end: float, dur: float, T: float, tick: int = -1) -> void:
	var C: Dictionary = AnimData.agency.get("rush_brace", {})
	if C.is_empty() or dur < float(C.get("min_ticks", 4)) * DT:
		return
	var en: float = float(C.get("enter_ticks", 1)) * DT
	var hold: float = float(C.get("hold_ticks", 4)) * DT
	var out: float = maxf(float(C.get("exit_ticks", 4)), 1.0) * DT
	if T < end - en - 0.0001 or T > end + hold + out:
		if not brace.is_empty() and bool(brace.on):
			brace.on = false
			brace.w = 0.0
		return
	var w: float = (smoothstep(end - en, end, T) if en > 0.0 else (1.0 if T >= end - 0.0001 else 0.0)) * (1.0 - smoothstep(end + hold, end + hold + out, T)) * float(C.get("w", 0.8))
	if w <= 0.001:
		return
	var row = C.get("fighters", {}).get(_fid, {})
	var id: String = String((row as Dictionary).get("air" if _air_w > 0.3 else "ground", C.get("pose", ""))) if row is Dictionary else String(row)
	if not AnimData.pose_exists(id):
		return
	if brace.is_empty() or not is_equal_approx(float(brace.end), end):
		brace = {"on": true, "end": end, "tick": -1, "w": w}   # a new stop: its arrival tick is the first frame at or after the rush's end
	brace.on = true
	brace.w = w
	if int(brace.tick) < 0 and T >= end - 0.0001:
		brace.tick = tick
	var p: AnimPose = AnimData.pose(id)
	for bn in C.get("bones", []):
		var i: int = AnimRig.index[String(bn)]
		q[i] = q[i].slerp(p.q[i], w)
	hips = hips.lerp(p.hips, w * float(C.get("hips_w", 1.0)))
	debug["braces"] = int(debug.get("braces", 0)) + 1


## A pose over the time since its beat: eased in over `rise`, held to `hold`, eased out by `end`.
func _window_pose(id: String, t: float, rise: float, hold: float, end: float) -> void:
	if t < 0.0 or t > end:
		return
	var w: float = smoothstep(0.0, rise, t) * (1.0 - smoothstep(hold, end, t))
	if w > 0.001:
		_mix_pose(AnimData.pose(id), w)


# ------------------------------------------------------------------ contact: the striking limb reaches the defender

## The defender's body point for a region (data/anim/sockets.json regions), in the defender's model space.
func _region_point(name: String) -> Vector3:
	var regs: Dictionary = AnimData.sockets.get("regions", {})
	var r: Dictionary = regs.get(name, regs.get("chest", {}))
	var bn: String = String(r.get("bone", "spine_2"))
	var off: Array = r.get("offset", [0, 3, 0])
	var bi: int = AnimRig.index[bn]
	if not _full_fk and not SOCKET_SET.has(bn):
		AnimPose.fk(q, hips, gq, gp)
		_full_fk = true
	return gp[bi] + gq[bi] * Vector3(float(off[0]), float(off[1]), float(off[2])) + root_off


## How far the striking part can reach from its root (the shoulder, the hip, the spine): the length of the chain for a two-bone
## limb, the distance to the tip for an aimed one. The tip is where the blow lands from (the wrist, the elbow, the head).
func _strike_tip(sk: Dictionary, a: int, b: int, c: int) -> Vector3:
	if String(sk.get("mode", "ik")) == "ik":
		return gp[c]
	var off: Array = sk.get("tip_offset", [0, 0, 0])
	return gp[c] + gq[c] * Vector3(float(off[0]), float(off[1]), float(off[2]))


func _strike_reach(sk: Dictionary, a: int, b: int, c: int) -> float:
	if String(sk.get("mode", "ik")) == "ik":
		return (gp[b] - gp[a]).length() + (gp[c] - gp[b]).length() - 0.5
	return (_strike_tip(sk, a, b, c) - gp[a]).length()


## IK the striking hand or foot onto the defender's body: the wrist (ankle) goes to the region's surface minus the fist, so
## the fist lands on him on the contact tick, and the hips lunge for what the arm cannot reach. The authored limb blends
## into the solved one by the contact weight, so the key poses stay the look and the defender's actual position decides
## where it lands. Nothing happens if the opponent is behind the thrower (the face override turns him first).
func _contact_ik(S: SimState, f) -> void:
	_contact_one(S, f, _ci_limb, false)
	if _ci_limb2 != "":
		_contact_one(S, f, _ci_limb2, true)


const LANDED_BACK: float = 40.0         # the furthest the body is set back for such a blow (model units)
const STEP_EASE: float = 4.0           # the most the body's step toward or from a defender changes in one solve after the contact (model units): no hop when a hold ends (`RenderAnim.step_latch`)
const MAKEUP_ALLOW: float = 2.5         # how far short of an in-reach target a hand or foot may end before the body makes it up (model units; anim_check allows 3)
const MAKEUP_MAX: float = 12.0          # the furthest the body moves to make that up (model units)
const MAKEUP_FROM: float = 0.75         # the contact weight the make-up starts at; it is whole at 1


## One striking limb onto the defender. A second limb of the same blow (second = true) reaches from where the first left the body:
## the hips' lunge is already in the pose and the step-in in `_step_x`, so it only asks for what is still missing.
func _contact_one(S: SimState, f, base_limb: String, second: bool) -> void:
	var opp = _ci_opp
	if opp == null or _ci_dmg <= 0.0 or (S.hordeOn and opp.out):   # (a pack body dropped at the landing is parked up and away: the blow is drawn as its key sets it, not reached up to it)
		return
	var oaf: AnimFighter = RenderAnim.fighter(S, opp)
	if oaf.version == 0:
		return
	var limb: String = base_limb
	var sided: bool = base_limb.contains("_")
	if _ci_side and sided:
		limb = base_limb.substr(0, base_limb.length() - 1) + ("l" if base_limb.ends_with("r") else "r")
	var kind: String = limb.get_slice("_", 0)
	var sk: Dictionary = AnimData.sockets.get("limbs", {}).get(kind, {})
	if sk.is_empty():
		return
	var aim: bool = String(sk.get("mode", "ik")) == "aim"
	var sfx: String = limb.substr(limb.length() - 1) if sided else "r"
	var zs: float = (1.0 if sfx == "r" else -1.0) if sided else 0.0
	var end_len: float = float(sk.get("end_len", 6.0))
	var lunge_max: float = float(sk.get("lunge_max", 8.0))
	var step_max: float = (float(sk.get("step_max", 10.0)) if _ci_step < 0.0 else _ci_step) * _ci_step_k
	var dx: float = SimWrap.sdx(f.x, opp.x)
	if S.depthOn:
		# fighters in depth: the rival is not on the plane, so the target is straight ahead of a body turned along the line (`depth_yaw`) at the three-axis distance; its reach on screen is the plane's
		var ddz: float = opp.z - f.z
		dx = (1.0 if dx >= 0.0 else -1.0) * sqrt(dx * dx + ddz * ddz)
	var rp: Vector3 = oaf._region_point(_ci_target)
	var mx: float = (dx + oaf.vface * rp.x) * vface
	if mx < 4.0 and not (S.hordeOn and not second and (not press.is_empty() or _ci_landed) and absf(float(_ci_latch_tc[0]) - _ci_tc) <= 0.0001):
		return   # (a horde blow that has latched its contact point keeps it: the seat stands almost on its mark and the mark's sway put the live point behind it, skipping the solve every other tick)
	var my: float = (opp.y - f.y) + rp.y
	if not press.is_empty() or _ci_landed:
		# a styled blow's held beat keeps the point it landed on: the defender's recoil must not drag the arm after him through the hold
		var li: int = 1 if second else 0
		if S.T >= _ci_tc - 0.0001 or _ci_landed:
			if absf(float(_ci_latch_tc[li]) - _ci_tc) > 0.0001:
				_ci_latch_tc[li] = _ci_tc
				_ci_latch[li] = Vector2(mx, my)
			else:
				mx = _ci_latch[li].x
				my = _ci_latch[li].y
	var surf: float = float(AnimData.sockets.get("regions", {}).get(_ci_target, {}).get("surface", 6.5))
	var tgt := Vector3(mx - surf - end_len - _smear_now(S.T) - _pr_dx - (_step_x if second else 0.0), my, float(sk.get("reach_z", 5.0)) * zs)
	if _ci_at_spark and not second:
		tgt = Vector3(_ci_spark.x - end_len, _ci_spark.y, tgt.z)
	var ix: Dictionary = AnimRig.index
	var a: int
	var b: int
	var c: int
	if aim:
		var abn: String = String(sk["bone"])
		a = ix[abn + "_" + sfx] if (sided and ix.has(abn + "_" + sfx)) else ix[abn]   # a bone with a side (upper_arm) or one without (spine_1)
		b = a
		c = ix[String(sk["tip"]) + ("_" + sfx if sided else "")]
	else:
		var ch: Array = sk["chain"]
		a = ix[String(ch[0]) + "_" + sfx]
		b = ix[String(ch[1]) + "_" + sfx]
		c = ix[limb]
	AnimPose.fk(q, hips, gq, gp)
	_full_fk = true
	var reach: float = _strike_reach(sk, a, b, c)
	# how far forward the shoulder must come (along x, the way the hips and the step move it) for the arm to just reach
	var d3: Vector3 = tgt - gp[a]
	var side2: float = d3.y * d3.y + d3.z * d3.z
	var need: float = d3.x - (sqrt(reach * reach - side2) if side2 < reach * reach else 0.0)
	need = maxf(need, 0.0)
	# the clavicle hunch brings the shoulder to meet it first (an arm blow; the legs and the head have no shoulder to give)
	var hm: float = float(sk.get("hunch_max", 0.0))
	if hm > 0.0 and need > 0.0 and AnimPose.hunch_auto and sided and not _ci_out:
		AnimPose.hunch(q, sfx, minf(need, hm) * _ci_w, 0.0)
		AnimPose.fk(q, hips, gq, gp)
		reach = _strike_reach(sk, a, b, c)
		d3 = tgt - gp[a]
		side2 = d3.y * d3.y + d3.z * d3.z
		need = maxf(d3.x - (sqrt(reach * reach - side2) if side2 < reach * reach else 0.0), 0.0)
	# above or below the arm's reach whatever the lunge (a defender on another level): the excess is what is left over
	var excess: float = need - lunge_max - step_max
	if side2 >= reach * reach:
		# off the line by more than the arm is long: the forward distance the lunge and the step cannot cover counts too (it was dropped, and a knee 3.3 short filed as in reach)
		excess = Vector2(maxf(d3.x - lunge_max - step_max, 0.0), sqrt(side2)).length() - reach
	elif need <= 0.0 and d3.length() > reach:
		excess = d3.length() - reach   # the target is behind the shoulder (the fighters overlap): no step forward helps
	var lunge: float = minf(need, lunge_max) * _ci_wb
	var step: float = clampf(need - lunge_max, 0.0, step_max) * _ci_wb
	# a kick whose hips are already past its target (the pose's own lunge, or a defender closer than the blow's range) would have to swing the thigh back through its limit: the body gives ground
	# instead, as far as data `min_fwd` asks (the foot's target at least that far ahead of the hip), at most `retreat_max` (homework 4's pulled frames: a front kick's thigh pulled 100 degrees)
	var min_fwd: float = float(sk.get("min_fwd", 0.0))
	if min_fwd > 0.0 and not aim and need <= 0.0 and (RenderAnim.hand_retreat if kind == "hand" else RenderAnim.kick_retreat):
		var back: float = clampf(min_fwd - d3.x, 0.0, float(sk.get("retreat_max", 12.0)))
		if side2 < reach * reach:
			back = minf(back, maxf(sqrt(reach * reach - side2) - d3.x - 1.0, 0.0))   # never so far that the foot no longer reaches
		if back > 0.0:
			step = -back * _ci_wb
			debug["retreats"] = int(debug.get("retreats", 0)) + 1
	# a blow that has ended the brawl is landed from closer than its key was drawn for: the limb is not folded back to reach him, the body is set back until the limb as drawn ends on him
	if _ci_landed and _ci_back and not second:
		var over: float = (_strike_tip(sk, a, b, c).x if aim else gp[c].x) - tgt.x
		if over > 0.0:
			# ... but never so far back that the limb no longer reaches him (a hook's tip lies past a target it comes round to)
			if _ci_w > 0.001:
				var d5: Vector3 = tgt - gp[a]
				var off2: float = d5.y * d5.y + d5.z * d5.z
				over = minf(over, maxf(sqrt(reach * reach - off2) - d5.x - 1.0, 0.0)) if off2 < reach * reach else 0.0
			lunge = 0.0
			step = -minf(over, LANDED_BACK) * _ci_wb
	if RenderAnim.step_latch:
		# a body set back to reach a defender is not let hop: the retreat is worked out from where the limb is, and the limb leaves its key for the follow, so the body moved forward 13 to 16 units in one tick when the hold ended.
		# After the contact the step changes by at most STEP_EASE a solve (the contact tick itself, and the hit-stop frames of it, are the solve's: a blow lands where the solve puts it, socket_check); a step that is wanted still comes, over a few ticks
		var li: int = 1 if second else 0
		if not is_equal_approx(float(_ci_stl_tc[li]), _ci_tc):
			_ci_stl_tc[li] = _ci_tc
		elif S.T > _ci_tc + DT * 0.5:
			step = clampf(step, float(_ci_stl[li]) - STEP_EASE, float(_ci_stl[li]) + STEP_EASE)
		_ci_stl[li] = step
	_step_x = (_step_x + step) if second else step
	var ik_t: Vector3 = tgt - Vector3(lunge + step + _pr_carry, 0.0, 0.0)   # the body drives on by the carry: the hand, held where it landed, is that much nearer the shoulder; the lunge was judged without it
	var qa0: Quaternion = q[a]
	var qb0: Quaternion = q[b]
	var gap: float
	if aim:
		# one bone turned so the tip points at the target: what the joint cannot reach is the gap, what is nearer is overshoot
		var tip: Vector3 = _strike_tip(sk, a, b, c)
		var dir_now: Vector3 = (tip - gp[a]).normalized()
		var dir_to: Vector3 = (ik_t - gp[a]).normalized()
		var qa_new: Quaternion = Quaternion(dir_now, dir_to) * gq[a]
		q[a] = gq[AnimRig.parent[a]].inverse() * qa_new
		q[a] = qa0.slerp(q[a], _ci_w)
		if RenderAnim.source_limits and AnimJoints.ik_limits:
			AnimJoints.clamp_bone(q, a, _rd.shape_key)   # an elbow or a knee blow turns the whole upper bone at the target: the turn stops at its limit and the tip is short, instead of a twist the last pass pulls
		gap = maxf(0.0, (ik_t - gp[a]).length() - reach)
	else:
		var pole: Vector3 = gp[b]   # the elbow (knee) stays on the side the authored pose has it, so the solved limb is its neighbour
		AnimPose.ik_limb(q, gq, gp, a, b, c, ik_t, pole, 1.0 if kind == "hand" else -1.0, _rd.shape_key, 0.0, RenderAnim.source_limits)
		q[a] = AnimJoints.slerp_limb(qa0, q[a], _ci_w) if AnimJoints.ik_limits else qa0.slerp(q[a], _ci_w)
		q[b] = qb0.slerp(q[b], _ci_w)
		if RenderAnim.source_limits and AnimJoints.ik_limits:
			# a plane the solve judged legal can still leave the blended upper bone a little past its range (the frame the held point is latched): stopped at the limit here
			if AnimJoints.bone_excess(q, a, _rd.shape_key) > 0.0:
				AnimJoints.clamp_bone(q, a, _rd.shape_key)
			if AnimJoints.bone_excess(q, b, _rd.shape_key) > 0.0:
				AnimJoints.clamp_bone(q, b, _rd.shape_key)
		# the gap is what the player sees: on the plane (the target's depth is a nominal reach_z, and the limit-respecting solve leaves the wrist a few units off it, which the side-on view cannot show). In depth (fighters off the plane) it stays three-dimensional
		gap = maxf(0.0, (ik_t - gp[c]).length() if S.depthOn else Vector2(ik_t.x - gp[c].x, ik_t.y - gp[c].y).length())
		if gap > 0.0 and (gp[c] - gp[a]).length() > (ik_t - gp[a]).length():
			gap = 0.0   # the limb folds no further than its joint allows, so it ends past a target that is nearer than that (inside the defender), not short of it
		# a target the limb is long enough to reach can still be one its shoulder or hip cannot turn to (a jab steeply up at a head): what the joint leaves short, the body makes up
		# only at the contact: the weight comes in over the blend's last quarter, so the wind-up and the follow-through keep the pose they had
		var mw: float = smoothstep(MAKEUP_FROM, 1.0, _ci_w)
		if RenderAnim.contact_makeup and not _ci_out and mw > 0.0 and excess <= 0.0 and gap > MAKEUP_ALLOW:
			var short := Vector2(ik_t.x - gp[c].x, ik_t.y - gp[c].y)
			var far: float = short.length()
			if far > MAKEUP_ALLOW:
				var move: Vector2 = short * (minf(far - MAKEUP_ALLOW, MAKEUP_MAX) / far)
				hips.x += move.x * mw
				hips.y += move.y * mw
				gap = maxf(0.0, gap - move.length() * mw)
				debug["makeups"] = int(debug.get("makeups", 0)) + 1
				debug["makeup_max"] = maxf(float(debug.get("makeup_max", 0.0)), move.length())
	if _ci_out:
		q[a] = qa0
		q[b] = qb0   # the last blow's limb is no longer ours to place: only the body's lunge and step go on
	hips.x += lunge
	debug["ik_frames"] += 1
	if second:
		if absf(S.T - _ci_tc) < DT * 0.5 and _ci_w > 0.99:
			debug["gap2_max"] = maxf(float(debug.get("gap2_max", 0.0)), gap)
			debug["gap2_n"] = int(debug.get("gap2_n", 0)) + 1
	elif absf(S.T - _ci_tc) < DT * 0.5 and _ci_w > 0.99 and _ci_tc != _gap_tc:
		_gap_tc = _ci_tc
		debug["gap_max"] = maxf(float(debug["gap_max"]), gap)
		debug["gap_sum"] += gap
		debug["gap_n"] += 1
		debug["gaps"].append(snappedf(gap, 0.1))
		debug["gaps"].append(snappedf(excess, 0.1))
		if gap > 1.5 and debug["notes"].size() < 40:
			var ex = S.dirS.ex
			debug["notes"].append("tick %d %s (%s): target %.0f u ahead, short by %.1f (need %.1f, lunge %.1f, step %.1f), %s %s dmg %.0f" % [S.tick, ex.kind if ex != null else "-", ex.tag if ex != null else "-", mx, gap, need, lunge, step, _ci_target, limb, _ci_dmg])


# ------------------------------------------------------------------ the horde's strikes (docs/animation/horde-strikes.md)

var _hs_ex = null                  # a private record of the seat's blow in the shape of an exchange (DirExchange.newEx, never put in the sim): the existing strike drawing reads it as it reads a brawl's
var _hs_t0: float = 0.0            # the record's own clock starts here
var _hs_at: int = 0                # the landing tick of the blow last taken up
var _hs_tc: float = -1.0e9         # when the last blow of the string lands
var _hs_beat = null                 # the strike beat of the blow on its way, and its rush beat (moved, not added again, when the sim moves the landing)
var _hs_rush = null
var _hs_n: int = 0                 # blows taken up, the record's number (it picks the piece and the side)
var _hs_pick: Dictionary = {}      # the piece chosen for each blow of the record, by the record's number and the blow's place in the string


## A seat's blow in a horde match as an exchange the strike drawing can read. The sim sends f.hd.w (1 X, 2 Y, 3 B) and f.hd.at (the tick it lands) when the press is thrown (DirHorde._throw), f.hd.t the tick the
## lunge's flight begins, and clears f.hd.at when the blow lands or is spoiled (a pack blow on the seat). Nothing is written to the sim. Null for anything that is not a seat with a blow on its way or in its follow-through.
func _horde_strike(S: SimState, f, T: float):
	if not RenderAnim.horde_strikes or not S.hordeOn or f.hd == null or f.hd.kind != 0 or f.out or f.hd.phase == 7:
		_hs_ex = null
		_hs_at = 0
		return null
	if DirHorde._tg(f, DirHorde.H_N) >= 2:
		_held_t = T
	var h = f.hd
	var me: int = S.fighters.find(f)
	# the sim paces a lunge by distance and moves the blow's landing tick while the seat flies (DirHorde._pace; h.t is 0 in flight, a new press sets it): the same blow, so its beats move and no second one is drawn
	if int(h.at) != 0 and int(h.at) != _hs_at and int(h.t) == 0 and _hs_ex != null and not _hs_ex.cancel and _hs_beat != null and S.tick < _hs_at + 2:
		_hs_at = int(h.at)
		var tm: float = T + float(_hs_at - S.tick) * DT
		_hs_ex.beats.erase(_hs_beat)
		_hs_beat.t = tm - _hs_t0
		var bi: int = _hs_ex.beats.size()
		while bi > 0 and _hs_ex.beats[bi - 1].t > _hs_beat.t:
			bi -= 1
		_hs_ex.beats.insert(bi, _hs_beat)
		if _hs_rush != null:
			_hs_rush.args["dur"] = maxf(_hs_beat.t - _hs_rush.t, DT)
		_hs_tc = tm
	elif int(h.at) != 0 and int(h.at) != _hs_at:
		_hs_at = int(h.at)
		var M = S.fighters[int(S.horde.mark[me])]
		var w: int = clampi(int(h.w), 1, 3)
		if _hs_ex == null or _hs_ex.cancel or T > _hs_tc + 0.4:   # (a cancelled record draws nothing more: a press after a spoiled blow takes a new one)
			_hs_ex = DirExchange.newEx(f, M, "light" if w == 1 else "heavy")
			_hs_ex.n = _hs_n
			_hs_t0 = T
		else:
			_hs_ex.D = M
			if w > 1:
				_hs_ex.kind = "heavy"
		_hs_n += 1
		var tc: float = T + float(_hs_at - S.tick) * DT
		var args: Dictionary = {"a": "A", "d": "D", "dmg": [20.0, 40.0, 60.0][w - 1], "o": {"big": w == 3, "class": "heavy" if w > 1 else "blow"}, "brawl": false, "bk": w, "strength": ["light", "medium", "heavy"][w - 1],
				"grade": "none", "k": _hs_n, "n": _hs_n, "closing": false, "charge": 0.0, "hand": "r" if (_hs_n % 2) == 1 else "l", "ender": false}
		if S.tick - _jg_slam_tick <= 2:
			args["slam"] = true   # the press said it (cue horde_blow "start", source "slam"): the piece drives down
		if _jg_press != "":
			args["press"] = _jg_press   # a press at a broken body: the director's piece is the one drawn
			_jg_press = ""
		if _fin_way != "":
			args["fin"] = _fin_way   # the finisher: its blow is its own (_fin_piece), thrown with the near arm
			args["hand"] = "r"
		if _pc_ks != "" and S.tick - _pc_tick <= 2:
			args["held"] = _pc_ks   # a charged release: the blow comes out of the hold, on the side it was held
			args["hand"] = "r"
			_pc_ks = ""
		# a held X (cue burst, DirHorde.heldBlow): one on one's burst row, planted, and at a broken body the director's own piece for each blow (no horde_blow "start" says it)
		var hn: int = DirHorde.heldBlow(f)
		if hn > 0:
			args["burst"] = hn - 1
			var held_piece: String = DirHorde.pressPiece(S, f)
			if held_piece != "":
				args["press"] = held_piece
		DirExchange.schedule(_hs_ex, tc - _hs_t0, "strike", args)
		_hs_beat = null
		_hs_rush = null
		var rargs: Dictionary = {}
		if hn == 0 and int(h.t) != 0 and int(h.t) < _hs_at:   # (a flurry's blow is thrown from where he stands)
			var rs: float = T + float(int(h.t) - S.tick) * DT   # the lunge: the seat flies to beside its mark, landing as the blow does
			rargs = {"dur": tc - rs, "entry": ""}
			DirExchange.schedule(_hs_ex, maxf(rs - _hs_t0, 0.0), "rush", rargs)
		for b in _hs_ex.beats:
			if b.op == "strike" and is_same(b.args, args):
				_hs_beat = b
			elif b.op == "rush" and is_same(b.args, rargs):
				_hs_rush = b
		_hs_tc = tc
	elif int(h.at) == 0 and _hs_ex != null and not _hs_ex.cancel and T < _hs_tc - DT * 0.75:
		_hs_ex.cancel = true   # spoiled before it landed (a pack blow hit the seat): the blows timed after this tick are not drawn
	if _hs_ex == null:
		return null
	if T > _hs_tc + 0.6:
		_hs_ex = null
		return null
	_hs_ex.t = (minf(T, _hs_tc) if _fin_stop else T) - _hs_t0   # a finish's stop holds the strike's clock at its contact
	return _hs_ex


const HORDE_BRIDGE: Array = ["hand", "foot"]   # the limbs that reach a mark at the brawl's contact spacing (58 units): a knee, an elbow or a head falls 5 to 10 units short of it


## A seat's blow in a horde match lands at the brawl's contact spacing, so its piece is one whose limb can bridge it (a hand or a foot), from the fighter's own lists. The pick the brawl's rule made stays when it already does.
func _horde_bridge(f, ex, ordinal: int, heavy: bool, current: String) -> String:
	if _bridges(current):
		return current
	var which: String = "heavy" if heavy else "light"
	var pool: Array = AnimData.picks[which]   # the generic pool, until the fighter's own lists are baked (the first seconds of a web build)
	if pair_key != "" and AnimData.pair_ready(pair_key):
		pool = AnimData.pair_lists[pair_key][which]
	var cand: Array = []
	for id in pool:
		if _bridges(String(id)):
			cand.append(String(id))
	if cand.is_empty():
		return current
	return String(cand[(_hash(int(ex.n), slot, 11) + 3 * ordinal) % cand.size()])


func _bridges(id: String) -> bool:
	var ks = AnimData.keysets.get(id)
	return ks != null and HORDE_BRIDGE.has(String(ks.get("limb", "hand_r")).get_slice("_", 0))


# ------------------------------------------------------------------ the juggle (docs/animation/juggle-plan.md; data/anim/horde.json "juggle"; holds hz.hold.jg_* of wave horde1)
# Encounter's cues say what happened to a broken pack body (horde_break, horde_juggle, horde_bounce, horde_slam, horde_fall "down"); its height and fall speed pick the pose between blows. Nothing is written to the sim.

var _jg: Dictionary = {}            # empty: not broken. until (the hit pose's end), hit (its pose), last (the last hit pose), cur, from (the pose drawn when cur began), shot (the pose last drawn), t0, ramp (s), slam_t, down, face
var _jg_slam_tick: int = -100       # a seat: the tick its press was said to slam
var _jg_press: String = ""          # a seat: the piece the director drew at its last press (DirHorde.pressPiece), "" at a body that was not broken
var _hs_rose: bool = false          # a seat: its last blow's piece in a juggle was a rising one (no rise follows a rise in the air, rulebook s05)
var _gd_w: float = 0.0              # a bruiser's standing guard: its weight
var _gd_jolt: float = -1.0e9        # when a guarded blow landed on it
static var _guard_script: GDScript = null
static var _guard_has: int = -1     # whether the director has guardUp (Encounter's slice A): looked for once


func _height(S: SimState, f) -> float:
	return f.y - SimFighter.floorFor(S, f, f.x, 0.0)


## A cue of the juggle said of this pack body (render_anim's consume). cam is the cue's text, bark its source.
# ------------------------------------------------------------------ the aimed finisher's follow-through (docs/animation/finish-hold.md; data/anim/horde.json "finish")
var _fin_way: String = ""           # the way of the finishing blow in hand, said at its press; "" for any other blow
var _fin_mark = null                # ... the body it was thrown at
var _fin_named: String = ""         # ... and the strike the director named for it, when it picks between two (finish.ownLast)
var _fin_on: String = ""            # the way whose follow-through is held, "" for none
var _fin_drawn: bool = false       # the last solve drew it: the solve after it is dropped is not skipped
var _fin_age: int = 0               # live ticks since the contact
var _fin_cut: int = -1              # ... and since the player acted, -1 if not
var _fin_stop: bool = false         # Encounter's stop at the blow (DirFinish.holding): the strike's own hit frame, held still until the body leaves
var _fin_body: int = -1             # ... the body it holds
var _fin_planned: bool = false      # ... the blow in hand was planned into something (fin_way_for)
var _fin_into: bool = false         # ... a planned set piece: its shape is read from the body's line as it leaves
var _fin_q: Array[Quaternion] = []  # ... the hit frame as drawn
var _fin_curl := Vector2.ZERO
var _fin_hips := Vector3.ZERO
var _fin_off := Vector3.ZERO
var _fin_hit: String = "down"       # on the held body: the side of data's juggle hits its frame is taken from
var _fin_blend: int = 0             # out of a stop: ticks since the body left, a freeze's too (the change to the shape is on screen time)
var fin_holder: AnimFighter = null   # (the held body's: the striker's solve, set by RenderAnim.solve)
var _fin_self = null                  # (the fighter this solve draws, kept while its finish is held)
var _fin_blow: bool = false           # this solve draws a finisher's own fist: the contact solve leaves it as authored
var _fin_quick: bool = false        # the follow-through out of a stop: the strike's release rate limit would make it late, so it stands aside
var _fin_stick := Vector2.ZERO      # the stick, guard, charge and right stick as they were at the contact
var _fin_held := [false, false, false]
var _fin_taken: int = 0             # the seat's blows taken at the contact
var _fin_hp: float = 0.0            # ... and its health


## The way the views take for a blow's cause. A finish planned into something (a house, a roof, a mountainside) has no fist or shape of its own: it takes
## those of the line planned to it (docs/animation/finish-hold.md): near level the straight ones, clearly down the down-and-away, clearly up the up ones.
func fin_way_for(S: SimState, f, cause: String) -> String:
	_fin_planned = cause == "into"
	return _fin_angle_way(_fin_plan_deg(S, f)) if _fin_planned else cause


## The planned line's angle above level, asked of the director the way it asks at the blow (DirFinish._plan). It reads only: the check holds the state's hash.
func _fin_plan_deg(S: SimState, f) -> float:
	var M = DirHorde._blowBody(S, f)
	var piece: int = DirHorde._tg(f, DirFinish.F_B)   # the house plus 1, -1 a mountainside, settled at the press
	if M == null or piece == 0:
		return 0.0
	var r: int = DirFinish.pressRow(f)
	var p: Dictionary = DirFinish._plan(S, f, M, DirFinish.INTO, false, piece, r, S.tick, DirFinish._hx(f, M))
	if int(p.way) != DirFinish.INTO:
		return 0.0   # nothing to fly into after all: the director calls it across, and it takes the straight ones
	return rad_to_deg(atan2(float(p.plan.uy), maxf(absf(float(p.plan.ux)), 0.001)))


static func _fin_angle_way(deg: float) -> String:
	return "up" if deg > 55.0 else "upAway" if deg > 20.0 else "downAway" if deg < -20.0 else "across"


## The director said at the blow how the body goes (the answer is the way its hit frame is for). A finish planned into something keeps the shape
## picked at its press; one that fell back to a plain line takes that line's.
func fin_struck(way: String) -> String:
	if not _fin_planned:
		return way
	_fin_planned = false
	if way == "into":
		return _fin_on if _fin_on != "" else "across"
	if _fin_on != "" and AnimData.horde.get("finish", {}).get("poses", {}).has(way):
		_fin_on = way
	return way


func on_finish_press(way: String) -> void:
	_fin_way = way
	_fin_named = _jg_press.trim_prefix("strike.") if way != "" else ""
	_fin_on = ""   # a new blow is the player acting: the hold is over at once
	_fin_stop = false
	_fin_quick = false
	_fin_q.clear()


## The blow in hand landed (or not). A way with no hold of its own (into: a planned set piece) takes the shape nearest the body's real line.
func on_finish_contact(S: SimState, f, landed: bool, stop: int = 0) -> void:
	var way: String = _fin_way
	_fin_way = ""
	if way == "" or not landed or f.hd == null:
		return
	var mine: int = S.fighters.find(f)
	var k: int = DirHorde._tg(f, DirFinish.F_HB) - 1 if stop > 0 else -1   # the body held (the target has already moved on)
	if k < 0 and mine >= 0 and mine < S.horde.mark.size():
		k = int(S.horde.mark[mine])
	var M = S.fighters[k] if k >= 0 else null
	var F: Dictionary = AnimData.horde.get("finish", {})
	if F.is_empty():
		return
	_fin_into = not F.poses.has(way)
	if _fin_into:
		way = _fin_line(M)
	_fin_on = way
	_fin_age = 0
	_fin_cut = -1
	_fin_quick = false
	_fin_self = f
	_fin_stop = stop > 0   # (no stop: the body leaves on this tick, and the follow-through starts on the blow)
	_fin_body = k
	_fin_q.clear()
	_fin_taken = int(f.hd.taken)
	_fin_hp = float(f.hp)
	_fin_hands(f)


## The shape nearest a body's line.
func _fin_line(M) -> String:
	if M == null:
		return "across"
	var line: float = rad_to_deg(atan2(float(M.vy), maxf(absf(float(M.vx)), 1.0)))
	return "up" if line > 55.0 else "upAway" if line > 20.0 else "spike" if line < -60.0 else "downAway" if line < -20.0 else "across"


## The stick, guard, charge and right stick as they are now: what "new" is measured from.
func _fin_hands(f) -> void:
	var i = f.input
	_fin_stick = Vector2(float(i.mx), float(i.my)) if i != null else Vector2.ZERO
	_fin_held = [bool(i.guard), bool(i.charge), bool(i.rsHeld)] if i != null else [false, false, false]


## The held body has left: the follow-through begins (from the hit frame, within in_ticks), and its hold is counted from here.
func on_finish_leave(S: SimState, f) -> void:
	_fin_stop = false
	_fin_quick = true
	_fin_age = 0
	_fin_blend = 1
	if _fin_into and _fin_body >= 0:
		_fin_on = _fin_line(S.fighters[_fin_body])
	_fin_hands(f)


## In the stop only the left hand frees you (a dodge or a guard, as DirFinish reads it); any other press is kept for later.
func _fin_freed(f) -> bool:
	var i = f.input
	return i != null and (i.dodge or i.guardPress or (i.guard and not _fin_held[0]))


## The finished body, told the way it will go: its frame in the stop.
func on_finish_struck(way: String) -> void:
	_fin_hit = "along" if way == "across" or way == "into" else "down"   # (folded round the fist: chin, crown or chest to it, the legs away)


## After every layer: in the stop the hit frame is drawn exactly as it was; just after it, the body moves from that frame to the shape.
const MEET_IN: float = 3.0     # how far into the part it is for the fist's end stands
const MEET_MAX: float = 45.0   # the most the held body is moved to meet it (model units)
const MEET_DOWN: float = 20.0  # ... and the most of that downward (the body may be near the ground)
const MEET_UP: float = 32.0    # ... or upward
const MEET_OUT: float = 6.0    # ticks the move takes to go once the body has left
const MEET_CLEAR: float = 12.0 # the struck trunk and legs are never drawn nearer than this to the middle of the striker's chest
const MEET_FACES: float = 11.0 # ... nor its head nearer than this to the striker's
const MEET_PUSH: float = 30.0  # ... pushed forward at most this far; when that does not get it clear it stays where the fist is
var _meet := Vector2.ZERO
var _meet_done: bool = false   # _meet_find ran to its end (the check reads it: a script error there stops it short)
var _meet_set: bool = false
var _meet_t: float = 0.0
## The send back past the striker (data/anim/horde.json finish, the way "past"): his body goes past in about three ticks, faster than the move to his hands eases out, so it is drawn up over the striker's shoulder
## for as long as it is close to him on the line. The lift follows the closeness, so no speed takes it through the chest. Picture only.
const PAST_OVER: float = 88.0    # how high over the striker's feet the middle of the body goes (units: the shoulder, and half the body's own depth)
const PAST_NEAR: float = 70.0    # whole inside half of this along the line, gone beyond it
const PAST_IN: float = 3.0       # ticks the lift takes to come in, from the hands letting go
const PAST_TICKS: float = 24.0   # after this the body is away whatever the distance says
var _past_by = null              # the striker it goes past, and when it left the hands
var _past_t: float = 0.0
const MEET_PARTS: Array = [["pelvis", "spine_1"], ["spine_1", "spine_2"], ["spine_2", "neck"], ["neck", "head"], ["thigh_l", "shin_l"], ["shin_l", "foot_l"], ["thigh_r", "shin_r"], ["shin_r", "foot_r"]]


## The struck body, held in its hit frame, is brought so that the part the blow is for sits on the fist or foot that struck. Picture only: its place in the sim is not touched. Worked out once, when the striker's pose is taken (the stop's second solve), kept while the two are held, and eased out over the body's first ticks of flight.
func _finish_meet(S: SimState, f) -> void:
	var stopped: bool = not _jg.is_empty() and bool(_jg.get("held", false)) and f.hd != null and DirFinish.held(f)
	if not stopped:
		_meet_set = false
		_past_lift(S, f)
		if _meet == Vector2.ZERO:
			return
		var w: float = 1.0 - smoothstep(0.0, MEET_OUT * DT, S.T - _meet_t)
		if w <= 0.0:
			_meet = Vector2.ZERO
			return
		_meet_put(f, _meet * w)
		return
	var a: AnimFighter = fin_holder
	_past_by = a._fin_self if a != null and a._fin_on == "past" else null
	_past_t = S.T
	if not _meet_set:
		if a == null or not a._fin_stop or a._fin_q.is_empty() or a._ci_limb == "" or a._fin_self == null:
			return
		_meet_set = true
		_meet = _meet_find(f, a)
	_meet_t = S.T
	_meet_put(f, _meet)


## The two bones a striking limb is read by: [the one its end is measured from, the one it points from]. A bone the data names without a side (thigh, upper_arm)
## takes the limb's own; one that has none (spine_1, head) stays. Empty when the body has no such bone.
static func meet_bones(limb: String, sk: Dictionary) -> Array:
	if sk.is_empty():
		return []
	var sfx: String = "_" + limb.get_slice("_", 1) if limb.contains("_") else ""
	var ik: bool = String(sk.get("mode", "ik")) == "ik"
	var tip: String = limb if ik else String(sk.get("tip", "")) + sfx
	var from: String = String(sk.get("chain", ["", ""])[1] if ik else sk.get("bone", ""))
	if AnimRig.index.has(from + sfx):
		from += sfx
	if not AnimRig.index.has(tip) and not ik:
		tip = String(sk.get("tip", ""))
	if not AnimRig.index.has(tip) or not AnimRig.index.has(from):
		return []
	return [AnimRig.index[tip], AnimRig.index[from]]


## The move as drawn (sim units on screen) that puts that part of this body on the striking limb's end.
func _meet_find(f, a: AnimFighter) -> Vector2:
	_meet_done = false
	var holder = a._fin_self
	var limb: String = a._ci_limb
	var sided: bool = limb.contains("_")
	if a._ci_side and sided:
		limb = limb.substr(0, limb.length() - 1) + ("l" if limb.ends_with("r") else "r")
	var kind: String = limb.get_slice("_", 0)
	var sk: Dictionary = AnimData.sockets.get("limbs", {}).get(kind, {})
	var ends: Array = meet_bones(limb, sk)
	if ends.is_empty():
		_meet_done = true
		return Vector2.ZERO   # (a strike this body has no bones for: the pose as it was)
	var agq: Array[Quaternion] = []
	agq.resize(AnimRig.N)
	var agp := PackedVector3Array()
	agp.resize(AnimRig.N)
	AnimPose.fk(a.q, a.hips, agq, agp)
	var tip: Vector3
	if String(sk.get("mode", "ik")) == "ik":
		var w: Vector3 = agp[ends[0]]
		tip = w + (w - agp[ends[1]]).normalized() * float(sk.get("end_len", 6.0))
	else:
		var off: Array = sk.get("tip_offset", [0, 0, 0])
		tip = agp[ends[0]] + agq[ends[0]] * Vector3(float(off[0]), float(off[1]), float(off[2]))
	var T2: Vector2 = _meet_screen(holder, a.vface, tip + a.root_off, holder)
	var dir: Vector2 = (T2 - _meet_screen(holder, a.vface, agp[ends[1]] + a.root_off, holder)).normalized()   # the way the limb points
	var bgq: Array[Quaternion] = []
	bgq.resize(AnimRig.N)
	var bgp := PackedVector3Array()
	bgp.resize(AnimRig.N)
	AnimPose.fk(q, hips, bgq, bgp)
	# the part the blow is for (the piece's own target), its near side on the fist's end
	var regs: Dictionary = AnimData.sockets.get("regions", {})
	var r: Dictionary = regs.get(a._ci_target, regs.get("chest", {}))
	var bi: int = AnimRig.index.get(String(r.get("bone", "spine_2")), AnimRig.index["spine_2"])
	var roff: Array = r.get("offset", [0, 3, 0])
	var part: Vector2 = _meet_screen(f, vface, bgp[bi] + bgq[bi] * Vector3(float(roff[0]), float(roff[1]), float(roff[2])) + root_off, holder)
	var move: Vector2 = T2 + dir * maxf(float(r.get("surface", 6.5)) - MEET_IN, 0.0) - part
	move.x = clampf(move.x, -MEET_MAX, MEET_MAX)
	move.y = clampf(move.y, -MEET_DOWN, MEET_UP)
	move.x += _meet_push(f, a, holder, agp, bgp, move)
	_meet_done = true
	return move


## A strike whose end sits close to its own body (the elbow of a forearm ram) would bring the struck body inside the striker: how far forward to take it so it is not.
func _meet_push(f, a: AnimFighter, holder, agp: PackedVector3Array, bgp: PackedVector3Array, move: Vector2) -> float:
	var chest: Vector2 = _meet_screen(holder, a.vface, agp[AnimRig.index["spine_2"]] + a.root_off, holder)
	var face: Vector2 = _meet_screen(holder, a.vface, agp[AnimRig.index["head"]] + a.root_off, holder)
	var pts: Array = []
	for part in MEET_PARTS:
		pts.append([_meet_screen(f, vface, bgp[AnimRig.index[part[0]]] + root_off, holder) + move, _meet_screen(f, vface, bgp[AnimRig.index[part[1]]] + root_off, holder) + move])
	var head: Vector2 = _meet_screen(f, vface, bgp[AnimRig.index["head"]] + root_off, holder) + move
	var fwd := Vector2(1.0 if a.vface >= 0.0 else -1.0, 0.0)
	for n in range(int(MEET_PUSH) + 1):
		var by: Vector2 = fwd * float(n)
		var clear: bool = (head + by).distance_to(face) >= MEET_FACES
		for s in pts:
			clear = clear and chest.distance_to(Geometry2D.get_closest_point_to_segment(chest, s[0] + by, s[1] + by)) >= MEET_CLEAR
		if clear:
			return fwd.x * float(n)
	return 0.0


func _past_lift(S: SimState, f) -> void:
	if _past_by == null:
		return
	var age: float = (S.T - _past_t) / DT
	if age > PAST_TICKS or age < 0.0:
		_past_by = null
		return
	var near: float = 1.0 - smoothstep(0.5 * PAST_NEAR, PAST_NEAR, absf(SimWrap.sdx(float(_past_by.x), float(f.x))))
	var lift: float = maxf(float(_past_by.y) + PAST_OVER - (float(f.y) + AnimRig.rest_local[1].y + hips.y + root_off.y), 0.0) * near * smoothstep(0.0, PAST_IN, age)
	debug["past_lift"] = lift
	if lift > 0.5:
		_meet_put(f, Vector2(0.0, lift))


## A move on screen, taken back into the model's own offset: the view turns a launched body by its spin and draws it three-quarter on.
func _meet_put(f, move: Vector2) -> void:
	debug["meet"] = move.length()
	var v: Vector2 = move.rotated(float(f.rot))
	root_off += Vector3(v.x * (1.0 if vface >= 0.0 else -1.0) / cos(_meet_turn(f)), v.y, 0.0)


## A model point of `who` where the view draws it, in sim units from `from` (the view's mirror, its three-quarter turn and a launched body's spin).
func _meet_screen(who, face: float, pt: Vector3, from) -> Vector2:
	var th: float = _meet_turn(who)
	var m: float = 1.0 if face >= 0.0 else -1.0
	var rel := Vector2(m * (pt.x * cos(th) - pt.z * sin(th)), pt.y - FighterView.PIVOT_Y).rotated(-float(who.rot))
	return Vector2(SimWrap.sdx(from.x, who.x), who.y - from.y + FighterView.PIVOT_Y) + rel


## The three-quarter turn the view draws this fighter at (FighterView._pose_angle), radians.
func _meet_turn(who) -> float:
	var a: float = float(RenderLook.TURN.get(who.state, RenderLook.TURN_DEFAULT))
	if who.state == "free" or who.state == "locked":
		a += float(RenderLook.TURN_STANCE[int(who.stance)])
	return deg_to_rad(clampf(a, 0.0, 89.0))


## The finisher's row: the named strike's (finish.named) when the director picks between two, else the way's (finish.strikes).
func _fin_row(f, way: String) -> Array:
	var C: Dictionary = AnimData.horde.get("finish", {})
	if _fin_named != "" and bool(DirFinish.cfg().get("ownLast", false)):
		var own: Array = C.get("named", {}).get(String(f.id), {}).get(_fin_named, [])
		if own.size() > 1:
			return own
	var by: Dictionary = C.get("strikes", {}).get(String(f.id), {})
	return by.get(way, by.get("across", []))


## The finisher's own blow for the way it is aimed: thrown with the near arm, so the follow-through comes out of the same arm. "" for a fighter with no row.
func _fin_piece(f, way: String) -> String:
	var row: Array = _fin_row(f, way)
	if row.size() < 2:
		return ""
	if not AnimData.keysets.has(String(row[0])):
		AnimData.ensure_wave(String(row[1]))
	if row.size() > 2 and String(row[2]).begins_with("zq."):
		AnimData.ensure_wave("pair3")   # (the send back past the striker: the catch and the heave are the grapple's throw behind him, loaded at the press)
	return String(row[0]) if AnimData.keysets.has(String(row[0])) else ""


func _finish_still(shv: Vector3) -> void:
	if _fin_on == "":
		_fin_q.clear()
		return
	if _fin_stop:
		var row: Array = _fin_row(_fin_self, _fin_on)
		if _fin_q.is_empty():
			if row.size() > 2 and String(row[2]) != "":   # (a straight punch has its own frame for the stop: the arm level at chest height, the hips in behind it)
				_set_pose(AnimData.pose(String(row[2])))
				_fin_curl = curl
			_fin_q = q.duplicate()
			_fin_hips = hips
			_fin_off = root_off - shv
		# the finisher's own fist is drawn as authored, so it latches no limb or part of its own: what is left there is the blow before it (a knee at the legs), and the meet below reads it
		var held_ks: Dictionary = AnimData.keysets.get(_part if _fin_blow else (String(row[0]) if row.size() > 2 else ""), {})
		if not held_ks.is_empty():
			_ci_limb = String(held_ks.get("limb", "hand_r"))
			_ci_side = false
			_ci_target = String(held_ks.get("target", "chest"))
		if row.size() > 2:
			curl = _fin_curl
			if _fin_on == "across":
				_ci_target = "gut"   # (under the ribs, so the body folds round the fist)
			elif _fin_on == "downAway" or _fin_on == "spike":
				_ci_target = "chest"   # (on the upper back, from above: the body folds under it with its head lowest)
		for b in range(AnimRig.N):
			q[b] = _fin_q[b]
		hips = _fin_hips
		root_off = _fin_off
	elif not _fin_q.is_empty():
		var into: float = smoothstep(0.0, float(AnimData.horde.finish.in_ticks), float(_fin_blend))
		if into >= 1.0:
			_fin_q.clear()
			return
		for b in range(AnimRig.N):
			q[b] = _fin_q[b].slerp(q[b], into)
		hips = _fin_hips.lerp(hips, into)
		root_off = _fin_off.lerp(root_off, into)


## Struck, or gone for another enemy: the hold is dropped on that tick, with no ease, so no held body takes a blow or slides off on a lunge.
func _fin_struck(f) -> bool:
	return (f.hd != null and int(f.hd.taken) > _fin_taken) or (f.state != "free" and not (_fin_stop and f.state == "charging")) or int(f.stunTicks) > 0 or float(f.hp) < _fin_hp - 0.01 or f.rush != null


## Has the player done something new since the contact? A press, a guard or charge or right stick not held then, or the stick pushed a new way. A stick still held the way the finish was aimed is not new.
func _fin_acted(f, F: Dictionary) -> bool:
	var i = f.input
	if i == null:
		return false
	if i.light or i.heavy or i.sig or i.dash or i.dodge or i.context or i.transform or i.rsStart or int(i.special) != 0 or int(i.taunt) != 0:
		return true
	if (i.guard and not _fin_held[0]) or (i.charge and not _fin_held[1]) or (i.rsHeld and not _fin_held[2]):
		return true
	var m := Vector2(float(i.mx), float(i.my))
	var push: float = float(F.stick_push)
	return m.length() > push and (_fin_stick.length() <= push or absf(_fin_stick.angle_to(m)) > deg_to_rad(float(F.stick_turn_deg)))


## The hold's share of the body this tick: in over in_ticks, whole to hold_ticks, out over out_ticks; cut_ticks once the player has acted.
func _fin_weight(F: Dictionary) -> float:
	var into: float = 1.0 if _fin_quick else smoothstep(0.0, float(F.in_ticks), float(_fin_age))   # out of a stop the blend is from the hit frame (_finish_still)
	var w: float = into * (1.0 - smoothstep(float(F.hold_ticks), float(F.hold_ticks) + float(F.out_ticks), float(_fin_age)))
	if _fin_cut >= 0:
		w *= 1.0 - smoothstep(0.0, float(F.cut_ticks), float(_fin_cut))
	return w


func _finish_layer() -> void:
	var F: Dictionary = AnimData.horde.get("finish", {})
	if F.is_empty() or _fin_age >= int(F.hold_ticks) + int(F.out_ticks) or (_fin_cut >= 0 and _fin_cut >= int(F.cut_ticks)):
		_fin_on = ""
		return
	var w: float = _fin_weight(F)
	debug["fin"] = _fin_on
	debug["fin_w"] = w
	if w <= 0.001:
		return
	_hd_snap = _hd_snap or w >= 0.5   # an authored beat in full: not smoothed back to the pose before, nor let down by the ragdoll
	_mix_pose(AnimData.pose(String(F.poses[_fin_on])), w)
	_ci_w *= 1.0 - w    # the body the limb was reaching for has gone
	_ci_wb *= 1.0 - w


func on_juggle(S: SimState, f, kind: String, cam: String, bark: String, T: float) -> void:
	var J: Dictionary = AnimData.horde.get("juggle", {})
	if J.is_empty() or not RenderAnim.juggle_poses:
		return
	if kind == "horde_guard":
		_gd_jolt = T
		return
	if _jg.is_empty():
		if kind == "horde_fall":
			return   # a body felled whole by one blow is the fallen picture's, not the juggle's
		_jg = {"until": -1.0e9, "hit": "", "last": "", "cur": "", "from": null, "shot": null, "t0": T, "ramp": DT, "slam_t": -1.0e9, "down": false, "face": _struck_from(S, f)}
		debug["juggles"] = int(debug.get("juggles", 0)) + 1
	match kind:
		"horde_break":
			var w: String = cam if J["break"].has(cam) else "medium"
			_jg.hit = String(J["break"][w])
			_jg.until = T + float(J["break"].ticks) * DT
			_jg.face = _struck_from(S, f)
		"horde_juggle":
			var sp: PackedStringArray = bark.split("/")
			var wt: String = sp[0] if J.hit_ticks.has(sp[0]) else "medium"
			var dr: String = sp[1] if sp.size() > 1 and J.hits.has(sp[1]) else "along"
			var order: Array = J.hits[dr]
			var pick: String = String(order[0])
			if pick == String(_jg.last):
				pick = String(order[1])   # two blows the same way never draw the same pose running
			_jg.hit = pick
			_jg.last = pick
			_jg.cur = ""   # the same pose twice still snaps anew
			_jg.until = T + float(J.hit_ticks[wt]) * DT
			_jg.slam_t = -1.0e9
			_jg.face = _struck_from(S, f)
		"horde_bounce":
			_jg.hit = String(J.bounce)
			_jg.until = T + float(J.bounce_ticks) * DT
			_jg.slam_t = -1.0e9
		"horde_slam":
			_jg.slam_t = T
			_jg.until = -1.0e9
		"horde_fall":
			if cam == "down":
				_jg.down = true
				_jg.until = -1.0e9


## The side the seat that struck it stands on: the nearest seat in the fight.
func _struck_from(S: SimState, f) -> float:
	var best: float = 1.0e18
	var side: float = 0.0
	for q in range(mini(SimHorde.seats, S.fighters.size())):
		var P = S.fighters[q]
		if P.out:
			continue
		var dx: float = SimWrap.sdx(f.x, P.x)
		if absf(dx) < best:
			best = absf(dx)
			side = -1.0 if dx < 0.0 else 1.0
	return side


## What the pose takes back of the view's turn for a broken body. The body tumbles at a share of the sim's spin (data spin_keep; none under Reduce motion), and that share is added up tick by tick, because a share of the wrapped angle
## would snap by most of a turn each time the angle wraps (the sim spins a sent body at 8 to 16 radians a second). On the ground, through a hit pose and through the slam it eases upright, so those read.
func _juggle_turn(S: SimState, f, low: bool, dt: float) -> float:
	var J: Dictionary = AnimData.horde.juggle
	var rot: float = float(f.rot)
	var moved: float = wrapf(rot - float(_jg.get("rot", rot)), -PI, PI)
	_jg.rot = rot
	var seen: float = wrapf(float(_jg.get("seen", 0.0)), -PI, PI)
	if low or S.T < float(_jg.until) or S.T - float(_jg.slam_t) < float(J.slam_ticks) * DT:
		seen = move_toward(seen, 0.0, dt * PI / (float(J.blend_ticks) * DT))   # (half a turn, the most it can be off, within the blend time)
	else:
		seen += moved * (0.0 if RenderAnim.reduced_motion else float(J.spin_keep))
	if bool(_jg.get("held", false)):
		seen = 0.0   # the stop's hit frame is upright from its first tick, and nothing turns until it leaves
	_jg.seen = seen
	return wrapf(rot - seen, -PI, PI)


## A broken body's picture. True when it has the body.
func _juggle_layer(S: SimState, f, h, H: Dictionary, T: float) -> bool:
	var stopped: bool = RenderAnim.finish_hold and RenderAnim.juggle_poses and DirFinish.held(f)
	if stopped and _jg.is_empty():
		_jg = {"until": -1.0e9, "hit": "", "last": "", "cur": "", "from": null, "shot": null, "t0": T, "ramp": DT, "slam_t": -1.0e9, "down": false, "face": _struck_from(S, f)}
	if _jg.is_empty():
		return false
	var J: Dictionary = H.get("juggle", {})
	if J.is_empty() or not RenderAnim.juggle_poses or h.phase == 1:
		_jg = {}
		return false
	var want: String = ""
	var blend: float = float(J.blend_ticks)
	var slammed: bool = T - float(_jg.slam_t) < float(J.slam_ticks) * DT
	var hitting: bool = T < float(_jg.until)
	if stopped:   # Encounter's stop at the finishing blow: the hit frame by the way it will go, upright, until it leaves
		_jg.until = T + DT
		_jg.slam_t = -1.0e9
		_jg.down = false
		slammed = false
		hitting = true
		want = String(J.hits[_fin_hit][0])
		if fin_holder != null and fin_holder._fin_self != null:
			var hrow: Array = fin_holder._fin_row(fin_holder._fin_self, fin_holder._fin_on)
			if hrow.size() > 3:   # (the striker's row names this body's frame: folded round a straight punch, or driven head down under an overhand)
				want = String(hrow[3])
			_jg.carry = int(J.slam_ticks) if hrow.size() > 3 and (fin_holder._fin_on == "downAway" or fin_holder._fin_on == "spike") else 0   # (driven down: the body keeps that shape into its flight, as long as a slammed one does)
		blend = 1.0
		if not bool(_jg.get("held", false)):
			_jg.face = _struck_from(S, f)
		_jg.held = true
	elif bool(_jg.get("held", false)):
		_jg.held = false
		_jg.until = -1.0e9
		_jg.carry_to = T + float(int(_jg.get("carry", 0))) * DT
		_jg.carry_pose = String(_jg.cur)
		_fin_hit = "down"
	if stopped:
		pass
	elif slammed:
		want = String(J.slam)
		blend = float(J.in_ticks)
	elif bool(_jg.down) or float(_jg.slam_t) > -1.0e8:
		want = String(J.down)
	elif T < float(_jg.get("carry_to", -1.0e9)) - 0.0001:
		want = String(_jg.carry_pose)
	elif hitting:
		want = String(_jg.hit)
		blend = float(J.in_ticks)
	else:
		var vy: float = float(f.vy)
		if _height(S, f) <= float(J.ground_h) and absf(vy) < 200.0:
			want = String(J.open)
		elif vy < float(J.drive_vy):
			want = String(J.drive)
			blend = float(J.in_ticks)
		elif vy < float(J.fall_vy):
			want = String(J.fall)
		else:
			want = String(J.hang)
	if want != String(_jg.cur):
		_jg.cur = want
		_jg.from = _jg.shot
		_jg.t0 = T
		_jg.ramp = maxf(blend, 1.0) * DT
	var k: float = smoothstep(0.0, float(_jg.ramp), T - float(_jg.t0) + DT)
	if hitting and not slammed and not stopped and RenderAnim.reduced_motion:
		k *= float(J.calm)
	if _jg.from != null:
		_set_pose(_jg.from)
	_mix_pose(AnimData.pose(want), k)
	var shot := AnimPose.new()
	shot.q = q.duplicate()
	shot.hips = hips
	shot.curl = curl
	_jg.shot = shot
	# the body is not fighting: the later layers (flight, ground, ragdoll, the joins) are shut out, as for the fallen
	_hd_snap = true
	_hd_limp = 1.0
	_hd_limp_pose = shot
	debug["juggle_pose"] = want
	return true


## A bruiser that isn't winding up holds its guard up (DirHorde.guardUp, once the director has it), and takes a guarded blow on its forearms (cue horde_guard).
func _horde_guard_layer(S: SimState, f, h, H: Dictionary, T: float, dtv: float) -> void:
	var J: Dictionary = H.get("juggle", {})
	if J.is_empty() or not RenderAnim.juggle_poses:
		_gd_w = 0.0
		return
	if _guard_has < 0:
		_guard_script = load("res://sim/director/horde.gd")
		_guard_has = 0
		for m in _guard_script.get_script_method_list():
			if String(m.name) == "guardUp":
				_guard_has = 1
	var up: bool = h.phase == 2 and _guard_has == 1 and bool(_guard_script.call("guardUp", S, f))
	var jolt: float = T - _gd_jolt
	var jn: float = float(J.guard_ticks) * DT
	if jolt >= 0.0 and jolt < jn:
		_horde_window(String(J.guard_jolt), jolt + DT, DT, jn * 0.5, jn, 1.0)
		if h.phase == 2:
			_gd_w = 1.0
		return
	_gd_w = move_toward(_gd_w, 1.0 if up else 0.0, dtv / maxf(float(J.guard_ease_ticks) * DT, DT))
	if _gd_w > 0.001 and h.phase == 2:
		_mix_pose(AnimData.pose(String(J.guard)), smoothstep(0.0, 1.0, _gd_w))
		_hd_snap = true


## The seat's piece against a juggle (the rulebook's rows in the data): a slam drives down; no rising blow follows a rising blow on a body in the air; on a body on the ground no stomp and nothing at the head.
func _juggle_pick(S: SimState, f, ex, ordinal: int, args: Dictionary, heavy: bool, current: String) -> String:
	var J: Dictionary = AnimData.horde.get("juggle", {})
	if J.is_empty() or not RenderAnim.juggle_poses:
		return current
	var rising: Array = J.rising
	var M: AnimFighter = RenderAnim.fighter(S, ex.D)
	var slam: bool = bool(args.get("slam", false))
	# a press at a broken body: the director drew the piece then, from Combat's juggle pools, and its record keeps the last two at that body from coming again. It is played as it is; the rows below stand when its pieces are not baked yet
	var named: String = AnimData.resolve_strike(pair_key, String(args.get("press", "")))
	if AnimData.keysets.has(named):
		_hs_rose = rising.has(named)
		debug["press_picks"] = int(debug.get("press_picks", 0)) + 1
		if slam:
			debug["slam_picks"] = int(debug.get("slam_picks", 0)) + 1
		return named
	if slam:
		var row: Array = J.slam_piece.get(String(f.id), {}).get(str(clampi(int(args.get("bk", 2)), 1, 3)), [])
		if row.size() == 2:
			if not AnimData.keysets.has(String(row[0])):
				AnimData.ensure_wave(String(row[1]))
			if AnimData.keysets.has(String(row[0])):
				_hs_rose = false
				debug["slam_picks"] = int(debug.get("slam_picks", 0)) + 1
				return String(row[0])
	if M._jg.is_empty():
		_hs_rose = rising.has(current)
		return current
	var down: bool = M._height(S, ex.D) <= float(J.ground_h)
	var bad := func(id: String) -> bool:
		return (_hs_rose and rising.has(id)) or (down and (J.no_ground.has(id) or String(AnimData.keysets[id].get("target", "chest")) == "head"))
	var got: String = current
	if bad.call(current):
		var pool: Array = AnimData.picks["heavy" if heavy else "light"]
		if pair_key != "" and AnimData.pair_ready(pair_key):
			pool = AnimData.pair_lists[pair_key]["heavy" if heavy else "light"]
		var near: Array = []
		var any: Array = []
		for id in pool:
			if not bad.call(String(id)):
				any.append(String(id))
				if _bridges(String(id)):
					near.append(String(id))
		if near.is_empty():
			near = any
		if not near.is_empty():
			got = String(near[(_hash(int(ex.n), slot, 17) + 3 * ordinal) % near.size()])
	_hs_rose = rising.has(got)
	return got


# ------------------------------------------------------------------ the kept target's body cue (docs/animation/target-body.md; data/anim/horde.json "target"; wave horde1 holds hz.hold.ready and hz.hold.square)
# The target spec's step 2 (docs/ep/proposals/target-feel-spec.md, "The body cue"): in Pile-On with the kept target on (data/director/interrupts.json target.enabled), a seat shows who it will hit by where it looks. Read from the
# sim every frame (the seat's mark while DirHorde.hasTarget; the cue horde_target only tells the new target to square up), written nowhere. With the switch off none of it runs.

var _tg_i: int = -1                 # the body this seat's head and chest are turned to (its slot), -1 for nobody
var _tg_cur: Vector2 = Vector2.ZERO # the gaze now, (yaw, pitch) in radians: the turn of the head and chest toward the target
var _tg_from: Vector2 = Vector2.ZERO
var _tg_to: Vector2 = Vector2.ZERO
var _tg_t0: float = -1.0e9          # when the gaze last changed its target
var _tg_mode: bool = false          # this frame the seat's look is the target's gaze (the head's look reads it)
var _tg_T: float = -1.0
var _rdy: float = 0.0               # the ready stance's weight (nobody targeted)
var _sq_ask: Array = []             # a square-up asked of this body: [seat, tick]; taken up (or refused) at the next solve
var _sq_t0: float = -1.0e9          # a pack body squaring up to a seat: when it began
var _sq_cut: float = -1.0           # ... when a wind-up (or a blow) cut it short
var _sq_seat: int = -1              # ... and to which seat; the body keeps its face on that seat while the seat targets it
var _sq_tick: int = -1000000        # the tick of its last square-up (at most one in the data's gap_ticks)


## The new target squares up to the seat (render_anim's horde_target_cue). Only asks: the body's phase decides in its layer.
func on_square_up(_S: SimState, seat: int, tick: int) -> void:
	_sq_ask = [seat, tick]


func _target_layer(S: SimState, f, T: float) -> void:
	var C: Dictionary = AnimData.horde.get("target", {})
	if C.is_empty() or not RenderAnim.target_body or not RenderAnim.horde_poses or not S.hordeOn or f.hd == null or not DirHorde.targetOn():
		_tg_mode = false
		_tg_i = -1
		_tg_cur = Vector2.ZERO
		_rdy = 0.0
		_sq_ask = []
		_sq_seat = -1
		_sq_t0 = -1.0e9
		return
	AnimData.ensure_wave("horde1")
	if f.hd.kind == 0:
		_seat_target(S, f, T, C)
	else:
		_square_layer(S, f, T, C)


## A seat: its head and chest turn to the target within the data's gaze_ticks (6), eased, from wherever they are (a change at any moment starts a new turn, so none is skipped or held back), and the ready stance when it has nobody.
func _seat_target(S: SimState, f, T: float, C: Dictionary) -> void:
	var dtv: float = clampf(T - _tg_T, 0.0, 0.1) if _tg_T >= 0.0 else 0.0
	_tg_T = T
	var me: int = S.fighters.find(f)
	var has: bool = DirHorde.hasTarget(f) and not f.out and f.hd.phase != 7
	var ti: int = int(S.horde.mark[me]) if has else -1
	var M = S.fighters[ti] if ti >= 0 else null
	var want: Vector2 = Vector2.ZERO
	if M != null:
		var ax: float = maxf(absf(SimWrap.sdx(f.x, M.x)), 40.0)
		want.y = clampf(atan2(M.y - f.y, ax), -float(C.pitch_max), float(C.pitch_max)) * float(C.pitch_k)
		if S.depthOn:
			want.x = clampf(atan2(M.z - f.z, ax), -float(C.yaw_max), float(C.yaw_max))
	if ti != _tg_i:
		_tg_from = _tg_cur
		_tg_t0 = T
		_tg_i = ti
		debug["tg_turns"] = int(debug.get("tg_turns", 0)) + 1
	_tg_to = want
	var gt: float = float(C.gaze_ticks) * DT
	var u: float = smoothstep(0.0, gt, T - _tg_t0)
	_tg_cur = _tg_from.lerp(_tg_to, u)
	# the lock-on: a short nod of the head and a lean of the chest into the new target, up and back over the same ticks, so a change reads even when the two targets stand at one height on one side
	_tg_cur.y += float(C.nod) * sin(PI * clampf((T - _tg_t0) / gt, 0.0, 1.0))
	var st: String = f.state
	_tg_mode = st != "launched" and st != "down" and st != "dropped" and f.beamCharge == null
	# nobody: the ready stance, once the last blow's follow-through is over; it never turns the body (the face is kept: _target_face)
	var R: Dictionary = C.ready
	var rw: float = 0.0
	if M == null and _hs_ex == null and st == "free" and f.beamCharge == null and f.hd.phase != 7:
		rw = 1.0 - smoothstep(float(R.calm[0]), float(R.calm[1]), Vector2(f.vx, f.vy).length())
	var rate: float = dtv / maxf(float(R.ease_ticks if rw > _rdy else C.gaze_ticks) * DT, DT)
	_rdy = move_toward(_rdy, rw, rate)
	if _rdy > 0.001 and AnimData.pose_exists(String(R.pose)):
		_mix_pose(AnimData.pose(String(R.pose), vface < 0.0), _rdy * float(R.weight))


## A pack body: the square-up to the seat that has just taken it for a target. One short pose; never over a wind-up (phase 3) or a blow, a reel or a fall; one in the data's gap_ticks.
func _square_layer(S: SimState, f, T: float, C: Dictionary) -> void:
	var Q: Dictionary = C.square
	var ph: int = int(f.hd.phase)
	var me: int = S.fighters.find(f)
	if not _sq_ask.is_empty():
		var seat: int = int(_sq_ask[0])
		var tk: int = int(_sq_ask[1])
		_sq_ask = []
		if (ph == 1 or ph == 2) and not f.out and tk - _sq_tick >= int(Q.gap_ticks):
			_sq_tick = tk
			_sq_t0 = T - float(S.tick - tk) * DT
			_sq_cut = -1.0
			_sq_seat = seat
			debug["tg_squares"] = int(debug.get("tg_squares", 0)) + 1
	if _sq_seat >= 0:
		var sf = S.fighters[_sq_seat]
		# it keeps its face on the seat while the seat targets it, and on through its own wind-up and blow when that seat is the one it is fighting (its mark); a wind-up on another seat, a reel or a fall let the face go
		if ph == 0 or ph >= 6 or f.out or not DirHorde.hasTarget(sf) or int(S.horde.mark[_sq_seat]) != me or ((ph == 3 or ph == 4 or ph == 5) and int(S.horde.mark[me]) != _sq_seat) 				or (_sq_t0 < -1.0e8 and int(S.horde.mark[me]) != _sq_seat):
			_sq_seat = -1   # (a body that fights another seat faces the one that took it for the length of the square-up only, then goes back to its usual face)
	if _sq_t0 < -1.0e8:
		return
	var dur: float = float(Q.ticks) * DT
	var u: float = (T - _sq_t0) / dur
	if ph >= 3 or ph == 0 or f.out:
		if _sq_cut < 0.0:
			_sq_cut = T
	var w: float = smoothstep(0.0, float(Q.in), u) * (1.0 - smoothstep(float(Q.out), 1.0, u))
	if _sq_cut >= 0.0:
		w *= 1.0 - smoothstep(0.0, 3.0 * DT, T - _sq_cut)
	if u >= 1.0 or (_sq_cut >= 0.0 and T - _sq_cut >= 3.0 * DT):
		_sq_t0 = -1.0e9
		_sq_cut = -1.0
		return
	if w > 0.001 and AnimData.pose_exists(String(Q.pose)):
		_mix_pose(AnimData.pose(String(Q.pose), vface < 0.0), w * float(Q.weight))


## The side a body faces for the kept target, or 2.0 when it has no say (the usual rules decide). Never over a blow's own turn (_hs_ex), an exchange, or a run faster than TRAVEL_FACE (a fighter flying hard faces the way it
## goes, as it does with the switch off: it does not fly backwards to keep its eyes on a target). A seat with a target faces it; a seat with nobody is drawn as the sim has it (f.face: the sim turns a free fighter to its mark, and
## Encounter moves the mark on a swing at the air or a refused shot, so that turn is drawn); a pack body that has squared up to a seat keeps its face on it (see _square_layer for how long).
func _target_face(S: SimState, f) -> float:
	if not RenderAnim.target_body or not RenderAnim.horde_poses or not S.hordeOn or f.hd == null or _hs_ex != null or f.state != "free" or f.beamCharge != null:
		return 2.0
	if not DirHorde.targetOn() or absf(f.vx) > TRAVEL_FACE:
		return 2.0
	if f.hd.kind != 0:
		if _sq_seat < 0:
			return 2.0
		var dsq: float = SimWrap.sdx(f.x, S.fighters[_sq_seat].x)
		return signf(dsq) if absf(dsq) > FACE_DEAD else 0.0
	if f.hd.phase == 7 or f.out:
		return 2.0
	var me: int = S.fighters.find(f)
	if DirHorde.hasTarget(f):
		var dx: float = SimWrap.sdx(f.x, S.fighters[int(S.horde.mark[me])].x)
		return signf(dx) if absf(dx) > FACE_DEAD else 0.0
	return float(f.face)


## The seat's head and chest toward the target: the pitch up or down to it, and (with depth on) the yaw toward its depth. Added over the pose like the look it replaces.
func _target_gaze() -> void:
	var C: Dictionary = AnimData.horde.get("target", {})
	var ix: Dictionary = AnimRig.index
	var amp: float = _rd_amp()
	var a: float = _tg_cur.y * amp
	var P: Array = C.pitch
	q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), a * float(P[0]))
	q[ix["neck"]] = q[ix["neck"]] * Quaternion(Vector3(0, 0, 1), a * float(P[1]))
	q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), a * float(P[2]))
	if _hs_ex == null and float(C.arm) > 0.0:
		_aim_arms(_tg_cur.y, float(C.arm))   # the guard's hands rise or fall to the target's height: at game size the head is a pixel, the arms are not
	if absf(_tg_cur.x) > 0.004:
		var y: float = -_tg_cur.x * (1.0 if vface >= 0.0 else -1.0) * amp   # a turn toward +z (the camera) is a negative rotation about y (AnimBody.set_yaw); a body turned the other way flips it
		var Y: Array = C.yaw
		q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 1, 0), y * float(Y[0]))
		q[ix["neck"]] = q[ix["neck"]] * Quaternion(Vector3(0, 1, 0), y * float(Y[1]))
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 1, 0), y * float(Y[2]))


# ------------------------------------------------------------------ the horde (docs/animation/horde-poses.md; data/anim/horde.json; wave horde1)

const HORDE_KINDS: Array = ["", "fodder", "bruiser", "speedster"]
const LIMP_TICKS: float = 3.0      # a felled body is shut to the later layers within this many ticks
# the swarm's posts (horde.json posts): where this pack body is waiting, and how much of the picture is on
var _po: String = ""                # close, off, shoulder, above, below or far
var _po_new: String = ""            # the post it is reading now, and since when: taken after `hold` ticks
var _po_new_t: float = -1.0
var _po_said: String = ""           # the post the sim named (cue horde_post)
var _po_w: Dictionary = {}          # post -> its weight now
var _hd_ph: int = -1               # the phase of this body's horde part when last seen (sim/director/horde.gd: 0 away, 1 arriving, 2 in the crowd, 3 winding up, 4 open after its blow, 5 reeling, 6 felled, 7 down)
var _hd_seq: Dictionary = {}       # the sequence playing: id, t0, dur, wt, out (ticks it eases out over), hold (the last phase holds), fade_t0 (a spoiled wind-up easing away)
var _hd_t0: float = -1.0           # when the phase's own picture began (the reel's window, the fall's ramp)
var _hd_end: float = -1.0          # when the reel's window ends
var _hd_rl0: float = -1.0          # when the reel being drawn began (the tick of the blow that started it)
var _hd_rt: int = -1               # that reel's end tick in the sim (f.hd.t): a blow on a body already reeling moves it, and starts the next reel
var _hd_blows: int = 0             # reels this body has begun: they alternate the two reel poses
var _sh_t0: float = -1.0           # a grunt's shrug of a light: when the blow landed (-1 none)
var _hf_tick: int = -100           # the sim tick of the last flurry half said of this body (cue horde_blow "half")
var _nd_t0: float = -1.0           # a half's small nudge: when it began (-1 none)
var _hd_arr_end: float = -1.0      # when the entrance's rush ends (the arrival window)
var _hd_taken: int = 0             # a seat's blows taken, when last seen
var _hd_fl_t0: float = -1.0        # a seat's flinch from a pack blow: when it began, how long (ticks)
var _hd_fl_n: int = 0
var _hd_worn: float = 0.0          # the worn read's weight, eased toward its stage's
var _hd_T: float = -1.0            # the time of the last solve
var _hd_snap: bool = false         # this solve plays one of the horde's authored beats: the join smoothing leaves it alone
var _sp_beat: String = ""          # the performed slide: the beat now, the one before, the mix between, its weight
var _sp_prev: String = ""
var _sp_u: float = 1.0
var _sp_w: float = 0.0
var _sp_v0: float = 0.0
var _sp_touch: float = 0.0          # the speed of the first touch of this flight: a second touch after a long hop is still the same plough
var _sp_bt: float = 0.0
var _sp_dir: float = 1.0
var _sp_x: float = 0.0
var _sp_was: bool = false
var _sp_gap: float = 0.0
var _sp_snap: bool = false
var _sp_gt: float = 0.0            # ground ticks spent in the beat
var _sp_hop: float = 0.0           # ticks off the ground
var _sp_tk: int = 0
var _sp_on: bool = false
var _sp_mood: String = ""
var _sg_on: bool = false             # the ground's answers in a skid (_sg_layer): the path's start, the next place to read, the places read,
var _sg_x0: float = 0.0              # the last place each of shoulders, hips and boots has passed, and what each is doing
var _sg_mark: float = 0.0
var _sg_st: Array = []
var _sg_seen := PackedInt32Array([-1, -1, -1])
var _sg_ev: Array = [null, null, null]
var _sg_since: int = 0
var skd_stage: Dictionary = {}   # checks and films only: stands in for the sim's f.skd (open, fallT, stopT) until a match has its own
var over_stage: int = -1   # checks and films only: ticks of a tumble left, standing in for the sim's (-1: read the sim's)
var _over_from: int = -1   # the match tick the tumble's picture began, and the ticks left as last read
var _over_left: int = 0
var _rdy_w: float = 0.0    # §4's "can take off" and "too tired" shapes, 0 to 1
var _spent_w: float = 0.0
var _br_from: int = -1     # the tick the last hard breath began, and the counts it watches for a payment
var _br_off: int = 0
var _br_stop: int = 0
var _br_fall: int = 0
var _off_on: bool = false
var _off_e: int = 0        # the take-off's last tick drawn, and the match tick it was: a take-off cut short eases out from there
var _off_tick: int = 0
var _off_pitch: float = 0.0
var _off_from: AnimPose = null
var _off_tilt: float = 0.0
var _dig_w: float = 0.0   # how far the hands are into the ground (the sim's `dig`)
var _dig_up: float = 0.0   # 0 the low digging shape, 1 the one with a knee under him
var _sg_calm: float = 0.0   # how far the ground's big answers are held off (LT is on)
var _lg_tick: int = -1000   # the tick of a let-go that did nothing: the hand that goes out and is knocked away
var _sp_fall0: int = 0   # how long this fall was when it began
var _sg_big: int = -1   # the station of this skid's one big answer (-1: the first strong bend met)
var _sg_way: float = 1.0   # 1: the ground rises into the body there, a limb catches; -1: it falls away, the legs leave the cut
var _sg_done: bool = false
var _sg_air: float = 0.0   # the longest the hop he is in has lasted, for the limbs' drift
var _sg_roll: float = 0.0
var _hd_limp: float = 0.0          # how limp the body is (the fallen or the downed): its pose is laid on again after every later layer
var _hd_limp_pose: AnimPose = null
var _hd_flat: float = 0.0          # how far the view's launch spin is taken back out (1 on the ground, 0 tumbling in the air)
var _ro_on: bool = false            # a felled body's roll over is counting (_roll_layer)
var _ro_ang: float = 0.0            # ... how far over it is drawn (radians, one whole turn at most)
var _ro_rot: float = 0.0            # ... the sim's rot as last read
var _ro_dir: float = 1.0
var _ro_tick: int = 0


## The horde's pictures on this body, read from its part in the run (f.hd; sim/director/horde.gd) and never written. Nothing happens with the horde switch off (S.hordeOn): the first line.
func _horde_layer(S: SimState, f, T: float) -> void:
	var H: Dictionary = AnimData.horde
	_hd_snap = false
	_hd_limp = 0.0
	if not RenderAnim.horde_poses or not S.hordeOn or f.hd == null or H.is_empty():
		_hd_ph = -1
		return
	AnimData.ensure_wave("horde1")
	var h = f.hd
	var calm: float = 0.6 if RenderAnim.reduced_motion else 1.0   # only the body's reactions (the flinch, the reel) are calmer under reduced motion: the tells, the worn read and the falls carry what the player must read, so they stay whole
	var dtv: float = clampf(T - _hd_T, 0.0, 0.1) if _hd_T >= 0.0 else 0.0
	_hd_T = T
	if h.phase != _hd_ph:
		_horde_enter(S, f, h, H, T)
		_hd_ph = h.phase
	if h.kind != 0 and _juggle_layer(S, f, h, H, T):
		return   # a broken body: the juggle draws it, not the reel, the fallen picture or the wind-up
	if h.kind == 2:
		_horde_guard_layer(S, f, h, H, T, dtv)
	if h.kind != 0 and H.get("posts", {}).get("enabled", false):
		_post_layer(S, f, h, H.posts, T, dtv)   # (before the sequences: a wind-up, a reel and a fall are laid over it)
	var dq: float = 1.0 / float(_prof.get("solve_hz", 60.0))
	# the worn read (a seat): the stance sags in stages, never a bar. The stage is the sim's (horde_worn: half, quarter; horde_last), the weight eases to it
	if h.kind == 0:
		var sw: Array = H.worn.stage_weight
		var target: float = float(sw[clampi(int(h.worn), 0, sw.size() - 1)])
		_hd_worn = move_toward(_hd_worn, target, dtv / maxf(float(H.worn.ease_ticks) * DT, DT))
		if _hd_worn > 0.001:
			_mix_pose(AnimData.pose(String(H.worn.pose)), _hd_worn)
		# the flinch of a pack blow that landed: the blow the seat was throwing is spoiled (sim), the body shows it for flinchTicks of the blow's own kind (a picture only)
		if int(h.taken) != _hd_taken:
			if int(h.taken) > _hd_taken:
				_hd_fl_n = _horde_flinch_ticks(S, f)
				_hd_fl_t0 = T
			_hd_taken = int(h.taken)
		if _hd_fl_t0 >= 0.0:
			var fl: Dictionary = H.flinch
			var fn: float = float(_hd_fl_n) * DT
			if T - _hd_fl_t0 >= fn:
				_hd_fl_t0 = -1.0
			else:
				_horde_window(String(fl.pose), T - _hd_fl_t0, float(fl.in_ticks) * DT, fn - float(fl.out_ticks) * DT, fn, float(fl.weight) * calm)
	# the sequence: a wind-up tell, a swing, a get-up
	if not _hd_seq.is_empty():
		var t0: float = float(_hd_seq.t0)
		var dur: float = float(_hd_seq.dur)
		var w: float = float(_hd_seq.wt)
		var out: float = float(_hd_seq.get("out", 0)) * DT
		if out > 0.0:
			w *= 1.0 - smoothstep(dur - out, dur, T - t0)
		if _hd_seq.has("fade_t0"):
			var fd: float = float(H.get("wind_out_ticks", 4)) * DT
			w *= 1.0 - smoothstep(0.0, fd, T - float(_hd_seq.fade_t0))
			if T - float(_hd_seq.fade_t0) >= fd:
				_hd_seq = {}
				w = 0.0
		if not _hd_seq.is_empty() and T > t0 + dur + 0.1 and not bool(_hd_seq.get("hold", false)):
			_hd_seq = {}
			w = 0.0
		if w > 0.001:
			var tq: float = minf(T, t0 + dur - 0.001) if bool(_hd_seq.get("hold", false)) else T   # a wind-up holds its loaded pose until the blow comes due
			_entry_layer(t0, dur, String(_hd_seq.id), tq, dq, w)
			_hd_snap = true
	if h.phase == 3 and h.kind != 0 and not _hd_seq.is_empty() and H.get("posts", {}).get("enabled", false):
		_post_held(H.posts.get("held", {}), T)
	# the shrug: a light on a winding grunt is soaked up (the sim keeps the wind-up). Laid over the wind-up, which plays on
	if _sh_t0 >= 0.0:
		_shrug_layer(H, h, T)
	# the entrance: a new pack body streaks in over the sim's rush (phase 1), the flat-out pose eased in and out over the rush's own ticks
	if h.phase == 1 and h.kind != 0 and _hd_arr_end > _hd_t0 and H.has("arrive"):
		var ar: Dictionary = H.arrive
		_horde_window(String(ar.pose), T - _hd_t0, float(ar.in_ticks) * DT, _hd_arr_end - _hd_t0 - float(ar.out_ticks) * DT, _hd_arr_end - _hd_t0, float(ar.weight))
	# the reel: struck and still up. Every blow that does not fell begins one of its own (a light on a body already reeling too), the two poses in turn, so a string reads blow by blow. It snaps on the blow's own tick and eases out at the end
	if h.phase == 5 and h.kind != 0 and f.state == "dropped":
		# knocked off its feet (DirOffFeet: in the air or lying, still phase 5): the fall draws it. A reel stretched over the fall's time would lie over it; what was playing ends
		_hd_rt = int(h.t)
		_hd_end = T
		_nd_t0 = -1.0
	elif h.phase == 5 and h.kind != 0:
		var rl: Dictionary = H.reel
		if int(h.t) != _hd_rt:
			_hd_rt = int(h.t)
			if rl.has("half") and S.tick - _hf_tick <= 1:
				# a flurry's half: a small nudge, and only where the body is not already reeling from a whole blow; it does not count in the turns of the two reels
				if T >= _hd_end:
					_nd_t0 = T
					debug["horde_halves"] = int(debug.get("horde_halves", 0)) + 1
			else:
				_hd_rl0 = T
				_hd_end = T + float(maxi(1, int(h.t) - S.tick)) * DT
				_hd_blows += 1
				debug["horde_reels"] = int(debug.get("horde_reels", 0)) + 1
		var rn: float = _hd_end - _hd_rl0
		var rid: String = String(rl.pose) if _hd_blows % 2 == 1 else String(rl.get("again", rl.pose))
		var J: Dictionary = H.get("juggle", {})
		if RenderAnim.juggle_poses and J.has("air_reel") and S.jugOn and _height(S, f) > float(J.air_h):   # (with the sim's juggle off, today's picture)
			rid = String(J.air_reel[(_hd_blows + 1) % 2])   # off the ground: nothing is planted
		_horde_window(rid, T - _hd_rl0 + float(rl.in_ticks) * DT, float(rl.in_ticks) * DT, rn - float(rl.out_ticks) * DT, rn, float(rl.weight) * (float(rl.get("calm", calm)) if RenderAnim.reduced_motion else 1.0))
	else:
		_hd_rt = -1
	if _nd_t0 >= 0.0:
		var hf: Dictionary = H.reel.get("half", {})
		var hn: float = float(hf.get("ticks", 0)) * DT
		var ht: float = T - _nd_t0
		if hf.is_empty() or ht >= hn or h.phase >= 6 or h.kind == 0:
			_nd_t0 = -1.0
		else:
			var rise: float = float(H.reel.in_ticks) * DT
			var hk: float = smoothstep(0.0, rise, ht + rise) * (1.0 - smoothstep(0.4 * hn, hn, ht))
			_mix_pose(AnimData.pose(String(H.reel.pose)), float(hf.weight) * hk * (float(H.reel.get("calm", calm)) if RenderAnim.reduced_motion else 1.0))
			_hd_snap = true
	# the fallen (a pack body knocked out: sent or launched, never killed) and the downed seat: limp, and it stays while the sim keeps the phase
	if h.phase == 6 or h.phase == 7:
		var fk: Dictionary = H.fallen if h.phase == 6 else H.down
		_hd_snap = true   # (a body that is out cold is not flown, braced or smoothed back to the pose it fell from)
		if h.phase == 6:
			# knocked off its feet: the fall's own keys (RenderAnim.fall_pose), whole from the first tick; the later layers are shut out within LIMP_TICKS
			_hd_limp_pose = RenderAnim.fall_pose(fk, T - _hd_t0)
			_mix_pose(_hd_limp_pose, float(fk.weight))
			_hd_limp = smoothstep(0.0, LIMP_TICKS * DT, T - _hd_t0) * float(fk.weight)
		else:
			var fw: float = smoothstep(0.0, float(fk.in_ticks) * DT, T - _hd_t0)
			_hd_limp_pose = AnimData.pose(String(fk.pose))
			_mix_pose(_hd_limp_pose, fw * float(fk.weight))
			_hd_limp = fw * float(fk.weight)


## A new phase of the body's horde part begins.
func _horde_enter(S: SimState, f, h, H: Dictionary, T: float) -> void:
	var was: int = _hd_ph
	var now: int = int(h.phase)
	var kn: String = HORDE_KINDS[clampi(int(h.kind), 0, 3)]
	if was == 3 and now != 4 and not _hd_seq.is_empty():
		_hd_seq["fade_t0"] = T   # a wind-up spoiled before it came due eases away
	else:
		_hd_seq = {}
	_hd_t0 = T
	if now == 3 and h.kind != 0:
		var id: String = String(H.wind.get(kn, ""))
		var PO: Dictionary = H.get("posts", {})
		if PO.get("enabled", false):
			var P = DirBrawl.rivalOf(S, f)
			var high: bool = P != null and f.y - P.y >= float(PO.above_bh) * DirBands.BH
			id = String(PO.wind_above.get(kn, PO.wind.get(kn, id))) if high else String(PO.wind.get(kn, id))
		if AnimData.entries.has(id):
			_hd_seq = {"id": id, "t0": T, "dur": float(maxi(1, int(h.at) - S.tick)) * DT, "wt": float(H.wind_weight), "hold": true}
			debug["horde_winds"] = int(debug.get("horde_winds", 0)) + 1
	elif now == 4 and h.kind != 0:
		var sid: String = String(H.swing.get(kn, ""))
		if AnimData.entries.has(sid):
			_hd_seq = {"id": sid, "t0": T, "dur": float(maxi(1, int(h.t) - S.tick)) * DT, "wt": float(H.swing_weight), "out": int(H.swing_out_ticks)}
			debug["horde_swings"] = int(debug.get("horde_swings", 0)) + 1
	elif now == 1 and h.kind != 0:
		_hd_arr_end = f.rush.end if f.rush != null else T + 16.0 * DT   # the sim's rush ends at its own time (the same clock as T)
	elif now == 7:
		debug["horde_downs"] = int(debug.get("horde_downs", 0)) + 1
	elif now == 2 and was == 7:
		var up: String = String(H.down.get("up", ""))
		if AnimData.entries.has(up):
			_hd_seq = {"id": up, "t0": T, "dur": float(AnimData.entries[up].dur) * DT, "wt": 1.0}   # a downed partner gets up at the wave's end (horde_up)


## The sim says a flurry's half landed on this pack body (cue horde_blow "half"): the blow counted half toward its toughness.
func on_half(tick: int) -> void:
	_hf_tick = tick


## The sim says this pack body shrugged a blow (cue horde_shrug).
func on_shrug(T: float) -> void:
	_sh_t0 = T
	debug["horde_shrugs"] = int(debug.get("horde_shrugs", 0)) + 1


## The absorb: the chest curls into the blow, the chin tucks, the hips press toward it and give a little, and it springs back. Added to what the body is doing, so the cocked arm and the wind-up's twist stay;
## no flinch plays for that blow (RenderAnim.consume). A reel or a fall ends it. Reduce motion leaves it whole: it is what the player must read.
func _shrug_layer(H: Dictionary, h, T: float) -> void:
	var sh: Dictionary = H.get("shrug", {})
	var n: float = float(sh.get("ticks", 0)) * DT
	var t: float = T - _sh_t0
	if sh.is_empty() or h.kind == 0 or h.phase == 5 or h.phase == 6 or t < -0.001 or t >= n:
		_sh_t0 = -1.0
		return
	var rise: float = float(sh.in_ticks) * DT
	var k: float = smoothstep(0.0, rise, t + rise) * (1.0 - smoothstep(n - float(sh.out_ticks) * DT, n, t))
	k *= float(sh.get("kinds", {}).get(HORDE_KINDS[clampi(int(h.kind), 0, 3)], 1.0))
	var ix: Dictionary = AnimRig.index
	for pair in [["spine_1", float(sh.spine)], ["spine_2", float(sh.chest)], ["neck", float(sh.neck)], ["head", float(sh.head)]]:
		var b: int = ix[pair[0]]
		q[b] = q[b] * Quaternion(Vector3(0, 0, 1), -float(pair[1]) * k)   # forward and down, toward the blow
	hips.x += float(sh.press) * k
	hips.y -= float(sh.sink) * k
	var bend: float = float(sh.get("knees", 0.0)) * k
	for s in ["_r", "_l"]:
		q[ix["thigh" + s]] = q[ix["thigh" + s]] * Quaternion(Vector3(0, 0, 1), bend)
		q[ix["shin" + s]] = q[ix["shin" + s]] * Quaternion(Vector3(0, 0, 1), -2.0 * bend)
	_hd_snap = true


## A window of one pose: in over `rise`, held to `hold`, out by `end` (seconds from its start), at weight `w`.
## A swarm wind-up that is held must not look frozen: it tightens toward the blow and trembles in place.
func _post_held(C: Dictionary, T: float) -> void:
	var t: float = T - float(_hd_seq.t0)
	var from: float = float(C.get("from_tick", 6)) * DT
	if C.is_empty() or t <= from:
		return
	var k: float = smoothstep(from, maxf(float(_hd_seq.dur), from + DT), t)
	var shake: float = 0.0 if RenderAnim.reduced_motion else sin(TAU * t / (float(C.get("tremble_ticks", 5)) * DT))
	var b: int = AnimRig.index["spine_2"]
	q[b] = q[b] * Quaternion(Vector3(0, 1, 0), float(C.get("tighten", 0.0)) * k) * Quaternion(Vector3(0, 0, 1), float(C.get("tighten", 0.0)) * k + float(C.get("tremble", 0.0)) * shake)
	hips.x += float(C.get("shake", 0.0)) * shake
	hips.y -= 3.0 * k
	debug["horde_held"] = k


func _post_layer(S: SimState, f, h, C: Dictionary, T: float, dtv: float) -> void:
	var now: int = int(h.phase)
	var P = DirBrawl.rivalOf(S, f)
	if now == 6 or now == 7 or now == 0 or f.state == "dropped" or P == null:
		_po = ""
		_po_w.clear()
		if now == 0:
			_po_said = ""   # (the place is empty: the next body's post is its own)
		return
	var want: String = ""
	if now == 2:
		want = _po_said if _po_said != "" else _post_read(S, f, P, C)
		if want != _po_new:
			_po_new = want
			_po_new_t = T
		if _po == "" or _po_said != "" or (want != _po and T - _po_new_t >= float(C.hold) * DT):
			if want != _po:
				debug["horde_post_" + want] = int(debug.get("horde_post_" + want, 0)) + 1
			_po = want
		want = _po
		if not _po_w.has(want):
			_po_w[want] = 0.0
	var step: float = dtv / maxf(float(C.in_ticks) * DT, DT)
	var order: Array = _po_w.keys()
	if want != "":
		order.erase(want)
		order.append(want)   # (the post now last: it lies over the one being left)
	var on: float = 0.0
	var dy: float = 0.0
	var per: float = 1.0
	var K: Dictionary = C.get("kinds", {}).get(HORDE_KINDS[clampi(int(h.kind), 0, 3)], {})
	for a in order:
		var w: float = move_toward(float(_po_w.get(a, 0.0)), 1.0 if a == want else 0.0, step)
		if w <= 0.0:
			_po_w.erase(a)
			continue
		_po_w[a] = w
		var Y: Dictionary = C.get(a, {})
		var id: String = String(K.get("pose", {}).get(a, Y.get("pose", "")))
		if AnimData.pose_exists(id):
			_mix_pose(AnimData.pose(id), w * float(C.weight))
		if w >= on:
			on = w
			dy = float(Y.get("dy", 0.0))
			per = maxf(float(Y.get("ticks", 40.0)) * DT, DT)
	if on <= 0.001:
		return
	# the hover, each body out of step with the others, and the step in or out as a lean from its own motion
	var calm: float = float(C.calm_bob) if RenderAnim.reduced_motion else 1.0
	var at: float = TAU * (T / (per * float(K.get("ticks_mul", 1.0))) + 0.37 * float(S.fighters.find(f)))
	hips.y += dy * float(K.get("dy_mul", 1.0)) * on * calm * sin(at)
	hips.x += float(K.get("step", 0.0)) * on * calm * sin(0.5 * at)   # (the restless one rocks in and out)
	var rel := Vector2(SimWrap.sdx(f.x, P.x), P.y - f.y)
	var closing: float = Vector2(f.vx - P.vx, f.vy - P.vy).dot(rel.normalized())
	var b: int = AnimRig.index["spine_1"]
	q[b] = q[b] * Quaternion(Vector3(0, 0, 1), -float(C.step_lean) * on * clampf(closing / float(C.step_speed), -1.0, 1.0))


## The post a waiting body is at, from where it is round the player it is on. Reads only.
func _post_read(S: SimState, f, P, C: Dictionary) -> String:
	var dx: float = SimWrap.sdx(P.x, f.x)
	var dy: float = f.y - P.y
	if dx * P.face < -0.5 * DirBands.BH and dy > -2.5 * DirBands.BH:
		return "shoulder"   # (behind him: 1 back and 2.8 up, or 2 down in the air; Game Design's 70 degrees)
	if dy >= float(C.above_bh) * DirBands.BH:
		return "above"
	if dy <= -float(C.below_bh) * DirBands.BH:
		return "below"
	if absf(dx) >= float(C.far_bh) * DirBands.BH:
		return "far"
	return "close" if absf(dx) <= float(C.close_bh) * DirBands.BH else "off"


## The sim names the post this pack body holds (cue horde_post).
func on_post(name: String) -> void:
	_po_said = name


func _horde_window(id: String, t: float, rise: float, hold: float, end: float, w: float) -> void:
	if t < 0.0 or t > end:
		return
	_hd_snap = true
	var k: float = smoothstep(0.0, maxf(rise, 0.001), t) * (1.0 - smoothstep(hold, maxf(end, hold + 0.001), t))
	if k * w > 0.001:
		_mix_pose(AnimData.pose(id), k * w)


## How many ticks a seat flinches: the kind of the pack body that just struck it (the one in its open phase against this mark, the latest), its blow's flinchTicks (a picture's number, data/fight/horde.json).
func _horde_flinch_ticks(S: SimState, f) -> int:
	var me: int = S.fighters.find(f)
	var best: int = 1
	var bt: int = -1
	for k in range(SimHorde.seats, S.fighters.size()):
		var g = S.fighters[k]
		if g.out or g.hd == null or g.hd.kind == 0 or g.hd.phase != 4 or S.horde.mark[k] != me:
			continue
		if int(g.hd.t) > bt:
			bt = int(g.hd.t)
			best = int(g.hd.kind)
	return int(SimHorde.packCfg(best).blow.flinchTicks)


## The free arm of a blow (the one that is not striking) may turn only so far in one solve (data `joints.json` `slew.free_arm_deg`, degrees a 60th of a second; homework 4b: the key poses
## of a blow put the free arm at a plane of its own and the blend from the guard to it turned the upper arm 60 to 120 degrees in two ticks, the elbow's plane flipping on the way, which
## reads as the arm snapping). The striking arm is the blow's own timing and is never slowed; neither is a two-limb blow's. The drawn arm keeps to the limit, and catches up on the next ticks.
const WING_SIG_BONES := ["pelvis", "spine_1", "spine_2", "neck", "head", "clavicle_r", "clavicle_l", "upper_arm_r", "forearm_r", "upper_arm_l", "forearm_l"]
const SHAKE_S: float = 6.0 / 60.0   # the contact-keyed shake of a blow with no hit-stop of its own: 6 ticks, decaying
const SLEW_BONES := ["upper_arm_r", "forearm_r", "upper_arm_l", "forearm_l"]
var _wing_sig: float = 1.0e9             # the idle wing check's last signature of the pose it judged (the spine, the clavicles and the arms): an unchanged idle pose is not judged again


func _free_arm_slew(dt: float, state: String = "") -> void:
	var ix: Dictionary = AnimRig.index
	var names: Array = SLEW_BONES
	if _sl_prev.size() != 4:
		_sl_prev.resize(4)
		_sl_have = false
	var limit: float = AnimJoints.slew_free_arm
	var strike: bool = RenderAnim.free_arm_slew and limit > 0.0 and _sl_have and _ci_limb2 == "" and (_part != "" or _ci_w > 0.001) and String(_ci_limb).contains("_") and dt > 0.0 and not (_fin_quick and _fin_on != "")
	var strike_side: String = ""
	var ttc: int = int(press.get("ticks_to_contact", 99)) if not press.is_empty() else 99   # ticks to the blow's contact (negative after it)
	if strike:
		strike_side = String(_ci_limb).substr(String(_ci_limb).length() - 1)
		if _ci_side:
			strike_side = "l" if strike_side == "r" else "r"
	if RenderAnim.carry_solve and dt > 0.0:
		if ttc == 0 and AnimData.follow_through.get("pieces", {}).has(_part):
			_rel_age = 1
			_rel_part = _part
		elif _rel_age > 0:
			_rel_age = _rel_age + 1 if _rel_age < 18 else 0
	var mx: float = deg_to_rad(limit) * minf(dt / DT, 3.0)
	if RenderAnim.debug_checks:
		debug["slew_state"] = "%s have=%s part=%s ciw=%.2f l2=%s dt=%.3f" % [str(strike), str(_sl_have), _part, _ci_w, _ci_limb2, dt]
	# a free arm caught in a wing between two keys (the elbow up and behind its shoulder, the forearm hanging from it) is drawn toward the guard arm by how much of a wing it is
	# (and a body that is standing or flying upright with no blow and no sequence: an idle arm can sit in one too)
	var idle_ok: bool = (state == "free" or state == "locked") and _part == "" and _seq.is_empty() and _ci_w < 0.001
	var skip_idle: bool = false
	if idle_ok and not strike and _wing_w[0] <= 0.001 and _wing_w[1] <= 0.001:
		# an idle body whose spine, clavicles and arms are the pose they were last tick (and had no wing then) is the same answer: it is not judged again (the check forward-kinematics the whole body)
		var sg: float = 0.0
		for bn in WING_SIG_BONES:
			var qq: Quaternion = q[int(ix[bn])]
			sg += qq.x + 2.0 * qq.y + 3.0 * qq.z + 4.0 * qq.w
		if absf(sg - _wing_sig) < 0.000001:
			skip_idle = true
		_wing_sig = sg
	else:
		_wing_sig = 1.0e9
	if not skip_idle and AnimJoints.wing_runtime > 0.0 and AnimData.pose_exists("stance.aggressive") and (strike or idle_ok or _wing_w[0] > 0.001 or _wing_w[1] > 0.001):
		var gd: AnimPose = AnimData.pose("stance.aggressive")
		var sides: Array = ["r", "l"]
		if strike or idle_ok:
			AnimPose.fk(q, hips, gq, gp)
		var upright: bool = true
		if idle_ok:
			var hd: Vector3 = gp[int(ix["head"])] - gp[int(ix["pelvis"])]
			upright = absf(hd.x) < 0.6 * hd.y   # judged against up: not a body laid over in flight
		for si in range(2):
			var sd: String = String(sides[si])
			var ua: int = int(ix["upper_arm_" + sd])
			var fa: int = int(ix["forearm_" + sd])
			var target: float = 0.0
			if (strike and sd != strike_side) or (idle_ok and upright):
				var sh: Vector3 = gp[ua]
				var el: Vector3 = gp[fa]
				var wr: Vector3 = gp[int(ix["hand_" + sd])]
				var fl: float = 180.0 - rad_to_deg((sh - el).normalized().angle_to((wr - el).normalized()))
				var s: float = clampf((el.y - sh.y - AnimJoints.wing_up) / 6.0, 0.0, 1.0) * clampf((el.y - wr.y - AnimJoints.wing_drop) / 8.0, 0.0, 1.0) * clampf((sh.x - el.x - AnimJoints.wing_back) / 4.0, 0.0, 1.0)
				if fl > rad_to_deg(AnimJoints.wing_psi):
					target = AnimJoints.wing_runtime * s
			# in over a few ticks, out over a few more: the correction itself must not be a snap
			_wing_w[si] = move_toward(_wing_w[si], target, (0.22 if target > _wing_w[si] else 0.12) * minf(dt / DT, 3.0))
			if strike and ttc == 0:
				_wing_w[si] = target   # on the contact tick the pose is the blow's key whatever came before (anim_check's tech consistency): the correction has arrived
			if _wing_w[si] > 0.001:
				q[ua] = q[ua].slerp(gd.q[ua], _wing_w[si])
				q[fa] = q[fa].slerp(gd.q[fa], _wing_w[si])
				debug["wing_fixes"] = int(debug.get("wing_fixes", 0)) + 1
	for k in range(4):
		var nm: String = String(names[k])
		var i: int = int(ix[nm])
		if strike and not nm.ends_with("_" + strike_side):
			var prev: Quaternion = _sl_prev[k]
			var ang: float = prev.angle_to(q[i])
			# the arm may not be late for the blow: with `ttc` ticks to the contact it may turn as much as it takes to be there on the contact tick (none left on that tick: it arrives), so the pose at
			# the contact is the key whatever the body came from (anim_check's tech consistency) and the approach is as smooth as the time allows
			var mx_now: float = mx
			if ttc >= 0 and ttc <= 8:
				mx_now = maxf(mx, 10.0 if ttc == 0 else ang / float(ttc))
			if ang > mx_now and ang > 0.0001:
				q[i] = prev.slerp(q[i], mx_now / ang)
				debug["slews"] = int(debug.get("slews", 0)) + 1
			if RenderAnim.source_limits and AnimJoints.ik_limits:
				# the arm held back by the rate limit can sit in a bend the pose itself never asks for; and an arm swung back through the shoulder's blind spot is brought out of it as it goes, not in one pull at the end
				if AnimJoints.bone_excess(q, i, _rd.shape_key) > 0.0:
					AnimJoints.clamp_bone(q, i, _rd.shape_key)
				if nm.begins_with("upper_arm"):
					AnimJoints.squeeze_arm_back(q, i, _rd.shape_key)
		elif strike and RenderAnim.source_limits and AnimJoints.ik_limits and nm.begins_with("upper_arm"):
			_release_slew(k, i, ttc)
			AnimJoints.squeeze_arm_back(q, i, _rd.shape_key)   # the striking arm keeps its own timing; only the shoulder's blind spot is kept clear of it
		_sl_prev[k] = q[i]
	_sl_have = true



## The striking arm's release after a listed blow (docs/animation/solve-carry.md; data/anim/follow_through.json `release_deg`): for the 17 ticks after the contact (through the next blow's wind-up, not its last two
## ticks) it may turn only so far a tick, so the contact solve letting go of it and the follow key taking the limb is not a pop of 40 or 50 degrees in one frame. The arm is late, never early.
func _release_slew(k: int, i: int, ttc: int) -> void:
	if not RenderAnim.carry_solve or _rel_age < 2 or (ttc >= 0 and ttc <= 2) or not AnimData.follow_through.get("pieces", {}).has(_rel_part):
		return
	var row: Dictionary = AnimData.follow_through["pieces"][_rel_part]
	var lim: float = deg_to_rad(float(row.get("release_deg", AnimData.follow_through.get("release_deg", 30.0))))
	var prev: Quaternion = _sl_prev[k]
	var ang: float = prev.angle_to(q[i])
	if ang > lim and ang > 0.0001:
		q[i] = prev.slerp(q[i], lim / ang)
		debug["release_slews"] = int(debug.get("release_slews", 0)) + 1
		if RenderAnim.source_limits and AnimJoints.ik_limits and AnimJoints.bone_excess(q, i, _rd.shape_key) > 0.0:
			AnimJoints.clamp_bone(q, i, _rd.shape_key)   # held back by the rate limit it can sit past its range: stopped at the limit here, as the free arm's is


## The side of the arm that is not striking while a one-limb hand blow is playing ("r" or "l"), or "" (no blow, a foot or a two-limb blow).
func _blow_free_side() -> String:
	if _ci_limb2 != "" or not (_part != "" or _ci_w > 0.001) or not String(_ci_limb).begins_with("hand_"):
		return ""
	var side: String = String(_ci_limb).substr(String(_ci_limb).length() - 1)
	if _ci_side:
		side = "l" if side == "r" else "r"
	return "l" if side == "r" else "r"


func _inertialise(dt: float, prof: Dictionary) -> void:
	var n: int = AnimRig.N
	if (_skip_inertia or not _form.is_empty()) and _ip_have:
		# a transformation plays inside a pause (no ticks, so nothing to settle a join on): its own beats are the easing, and
		# the way back into the fight is inertialised once the ticks run again
		for i in range(n):
			_ip_raw[i] = q[i]
			_ip_cur[i] = Quaternion.IDENTITY
		_ip_hraw = hips
		_ip_hcur = Vector3.ZERO
		_ip_active = false
		return
	if not _ip_have:
		_ip_have = true
		_ip_raw.resize(n)
		_ip_off.resize(n)
		_ip_cur.resize(n)
		for i in range(n):
			_ip_raw[i] = q[i]
			_ip_off[i] = Quaternion.IDENTITY
			_ip_cur[i] = Quaternion.IDENTITY
		_ip_hraw = hips
		return
	var jump: bool = false
	var skip_side: String = _blow_free_side() if RenderAnim.free_arm_slew else ""   # the free arm's own pose is the slew's business: its jump must not start a join of the whole body (the su_hammer step)
	var sk_a: int = -1
	var sk_b: int = -1
	var sk_c: int = -1
	if skip_side != "":
		sk_a = int(AnimRig.index["upper_arm_" + skip_side])
		sk_b = int(AnimRig.index["forearm_" + skip_side])
		sk_c = int(AnimRig.index["clavicle_" + skip_side])
	for i in range(n):
		if i == sk_a or i == sk_b or i == sk_c:
			continue
		if absf(q[i].dot(_ip_raw[i])) < _ip_cos:
			jump = true
			break
	if jump and (_blow_snap or _hd_snap) and not RenderAnim.blow_join:
		jump = false   # (the horde's tells and swings are authored beats too: smoothed as joins they were dragged back to the pose before)
	if jump:
		# continuity: what was drawn last solve (the old pose with the offset it carried) minus the new raw pose
		for i in range(n):
			_ip_off[i] = (_ip_cur[i] * _ip_raw[i]) * q[i].inverse()
		_ip_hoff = (_ip_hraw + _ip_hcur) - hips
		_ip_t = 0.0
		_ip_active = true
		# a join close to a blow must be spent by the contact tick (the contact key is exact), so it settles in the time left
		var dur0: float = float(prof.get("inertia_s", INERTIA_SNAPPY if float(prof.get("solve_hz", 60.0)) < 59.0 else INERTIA_FLUID))
		_ip_dur = dur0 if _tc_left < 0.0 else minf(dur0, maxf(_tc_left - 2.0 * DT, 0.0))
	for i in range(n):
		_ip_raw[i] = q[i]
	_ip_hraw = hips
	if not _ip_active:
		_ip_acc = 0.0
		return
	var idt: float = minf(_ip_acc, 0.1)
	_ip_acc = 0.0
	_ip_t += idt
	var w: float = 1.0 - smoothstep(0.0, _ip_dur, _ip_t) if _ip_dur > 0.0 else 0.0
	var limit_join: bool = RenderAnim.source_limits and AnimJoints.ik_limits
	for i in range(n):
		var o: Quaternion = Quaternion.IDENTITY.slerp(_ip_off[i], w)
		var raw_q: Quaternion = q[i]
		q[i] = o * raw_q
		if limit_join and AnimJoints.kind[i] != AnimJoints.KIND_NONE:
			# the join's offset is the old pose's bend carried over the new one; on a jointed bone it can take the sum past the limit (an upper arm twisted 60 degrees for a few ticks). The offset is
			# trimmed on that bone until the sum is no worse than the pose itself, so there is nothing for the last pass to pull
			if AnimJoints.bone_excess(q, i, _rd.shape_key) > 0.02:
				q[i] = raw_q
				var raw_ex: float = AnimJoints.bone_excess(q, i, _rd.shape_key)
				var ws: float = w
				for it in range(5):
					ws *= 0.5
					o = Quaternion.IDENTITY.slerp(_ip_off[i], ws)
					q[i] = o * raw_q
					if AnimJoints.bone_excess(q, i, _rd.shape_key) <= raw_ex + 0.02:
						break
				if AnimJoints.bone_excess(q, i, _rd.shape_key) > raw_ex + 0.02:
					o = Quaternion.IDENTITY
					q[i] = raw_q
		_ip_cur[i] = o
	_ip_hcur = _ip_hoff * w
	hips += _ip_hcur
	if w <= 0.0:
		_ip_active = false
		for i in range(n):
			_ip_cur[i] = Quaternion.IDENTITY
		_ip_hcur = Vector3.ZERO


## How far behind the anchor the body is drawn now (the contact catch's smear); the contact solve reaches that much further.
func _smear_now(T: float) -> float:
	if _smear == 0.0:
		return 0.0
	var sp: float = (T - _smear_t0) / 0.05
	return 0.0 if sp >= 1.0 else _smear * (1.0 - smoothstep(0.0, 1.0, sp))


func _set_lag(k: float) -> void:
	if k == _lag_k:
		return
	_lag_k = k
	for i in range(AnimRig.N):
		_lag[i] = AnimData.bone_lag[i] * k / 0.45


## The timing profile for a kind of part (light, heavy, chain, rush, launch, power): Orb's mix unless a style is forced.
func _part_prof(kind: String) -> Dictionary:
	if RenderAnim.style_forced():
		return _prof
	var nm: String = String(AnimData.by_part.get(kind, ""))
	return AnimData.profile(nm) if nm != "" else _prof


# ------------------------------------------------------------------ beam, reactions, springs

func _rd_amp() -> float:
	return 0.35 if RenderAnim.reduced_motion else 1.0


## One sim tick of the ragdoll, from the fighter's own state (never random, never written back). Velocity and acceleration are
## taken in the body frame: the body is rotated by the sim's rot, mirrored by the visual facing. A launch, a slam, a skid, a
## brace before the ground and a tuck in a spin are all this one controller.
## How much each ragdoll degree of freedom may move: a broken arm hangs heavy, so its three (upper arm, its sideways swing and forearm) move at a third
## while the body tumbles or settles (a limp arm does not whip like a good one); every other one is free.
func _rd_scale() -> PackedFloat32Array:
	if not _arm_broken:
		return PackedFloat32Array()
	var sc := PackedFloat32Array()
	sc.resize(AnimRagdoll.N)
	for i in range(AnimRagdoll.N):
		sc[i] = 1.0
	var base: int = 5 if _hang_right else 2
	for j in range(3):
		sc[base + j] = 0.33
	sc[16 if _hang_right else 15] = 0.33   # the broken arm's twist hangs with it
	return sc


## RG0: which side of the body met a surface whose outward normal is (nx, ny) in the world: +1 the front (a fold), -1 the back (an arch), +1 again when it was nearer the head or the feet
## (the plain fold of before). The body's frame is the one the controller uses: mirrored by the facing, turned by the sim's rot.
func _hit_side(nx: float, ny: float) -> float:
	if not RenderAnim.rd_variety:
		return 1.0
	var c: float = cos(_rd_rot)
	var sn: float = sin(_rd_rot)
	var ox: float = nx * vface
	var bx: float = ox * c - ny * sn
	var score: float = -bx   # the surface is on the side the body's x points to when the normal points the other way
	if absf(score) < AnimRagdoll.side_dead:
		return 1.0
	return clampf(score / 0.6, -1.0, 1.0)


func _rd_tick(S: SimState, f, dt: float) -> void:
	if f.state == "intro" and RenderAnim.intro_poses:
		return   # the fall is scripted: nothing in the ragdoll should answer its speed
	if not RenderAnim.layer("ragdoll"):
		if _rd.out_w > 0.0 or _rd.energy() > 0.0:
			_rd.reset()
		_rd_have = false
		return
	var t0: int = Time.get_ticks_usec() if RenderAnim.debug_checks else 0
	var amp: float = _rd_amp()
	var vw := Vector2(f.vx, f.vy)
	var aw := Vector2.ZERO
	if _rd_have:
		aw = (vw - _rd_vw) / maxf(dt, 0.0001) + Vector2(0.0, 1000.0)
		if aw.length() > AnimRagdoll.a_max:
			aw = aw.normalized() * AnimRagdoll.a_max
	_rd_vw = vw
	var m: float = vface
	var c: float = cos(f.rot)
	var sn: float = sin(f.rot)
	var vo := Vector2(vw.x * m, vw.y)
	var ao := Vector2(aw.x * m, aw.y)
	var vl := Vector2(vo.x * c - vo.y * sn, vo.x * sn + vo.y * c)
	var al := Vector2(ao.x * c - ao.y * sn, ao.x * sn + ao.y * c)
	if _ab_w > 0.01:
		al *= 1.0 + (float(AnimData.brake.get("whip", 2.0)) - 1.0) * _ab_w   # braking: the limbs and cloth stream forward
	var st: String = f.state
	var sliding: bool = f.slide > 0.0
	var flying: bool = (st == "launched" or st == "dropped") and not sliding
	var speed: float = vw.length()
	_rd_rot = f.rot
	_fid = String(f.id)
	_rd.n_on = AnimRagdoll.N if (RenderAnim.rd_oop and not RenderAnim.reduced_motion) else AnimRagdoll.N_BASE   # reduced motion keeps the body in its plane
	_rd.weighted = RenderAnim.rd_weight
	if RenderAnim.rd_weight and (S.tick - _rd_tier_tk >= 12 or S.tick < _rd_tier_tk):
		_rd_tier_tk = S.tick   # the mass and the opponent's tier change rarely: read them twelve ticks apart, not every tick
		_rd.mass = float(AnimRagdoll.mass_of.get(String(f.id), AnimRagdoll.mass_of.get("default", 1.0)))
		var rdo = _opponent(S, f)
		_rd.tier = float(rdo.tier) if rdo != null else 1.0
	if RenderAnim.rd_variety and flying and not _rd_prev_flying:
		_rd_flights += 1
		_rd.set_flail_seed(slot, int(f.launchN), _rd_flights, vw.length())
	_rd_prev_flying = flying
	if _rd_have:
		# a slam (flight to down) folds the body; a skid starting from a flight whips it
		if st == "down" and _rd_prev_state == "launched":
			_rd.crumple(clampf(_rd_prev_speed / 3000.0, 0.3, 1.5), amp, _hit_side(0.0, 1.0))
		elif st == "down" and _rd_prev_state != "down" and is_same(S.game.ko, f):
			_rd.crumple(0.9, amp)
			_rd.kick(0, 6.0 * amp)
			debug["ko_falls"] += 1
		elif sliding and not _rd_prev_slide and _rd_prev_state == "launched":
			_rd.crumple(clampf(_rd_prev_speed / 4000.0, 0.2, 0.9), amp)
	if not _shape_set:
		_shape_set = true
		_rd.set_shape(String(f.id))
		_rd.phase = float(slot) * 0.9
	var free_t: float = 0.0
	var tuck: float = 0.0
	var brace: float = 0.0
	var skid: float = 0.0
	var crum: float = 0.0
	var flail: float = 0.0
	if flying:
		# the early launch is a flail (limbs thrown about); the body tucks only at a high spin and only after the first moments
		free_t = 0.6 if st == "dropped" else 0.85   # a drop was a shot, not a throw: looser than a stand, looser less than a launch
		tuck = AnimRagdoll.tuck_max * smoothstep(AnimRagdoll.tuck_spin.x, AnimRagdoll.tuck_spin.y, absf(f.spin)) * smoothstep(AnimRagdoll.tuck_after.x, AnimRagdoll.tuck_after.y, f.stateT) * (0.65 + 0.35 * cos(f.rot * 0.5))
		var fdur: float = _rd.fam_dur * _rd.launch_dur if RenderAnim.rd_variety else 1.0
		flail = (1.0 - smoothstep(AnimRagdoll.flail_fade.x * fdur, AnimRagdoll.flail_fade.y * fdur, f.stateT)) * (1.0 - tuck)
		flail *= 1.0 - _ab_w
		if f.vy < -200.0 and f.aimB < 0:
			var h: float = f.y - WorldWater.floorAt(S, f.x, f.z)
			if h > 0.0:
				var tc: float = (f.vy + sqrt(f.vy * f.vy + 2000.0 * h)) / 1000.0
				brace = 1.0 - smoothstep(AnimRagdoll.brace_time.x, AnimRagdoll.brace_time.y, tc)
				brace *= 1.0 - tuck * 0.5
				flail *= 1.0 - brace
	elif sliding:
		free_t = 0.55
		skid = AnimRagdoll.skid_w
	elif st == "down":
		free_t = 0.25 if f.stateT < 0.6 else 0.0
		crum = AnimRagdoll.crumple_down_w if f.stateT < 0.7 else 0.0
	# E: the defender's side. The blow the attacker is about to land is in the beat list ahead of time: a heavy one is braced for
	# (arms up, chin down, in the fighter's own brace shape) in the last 0.25 s, and a blow that misses (no damage) is flinched at
	var exc = S.dirS.ex
	var pre: float = 0.0
	if exc != null and exc.D == f and not flying and not sliding and st != "down" and RenderAnim.layer("defender"):
		var nb: Array = _next_blow(exc)
		if not nb.is_empty():
			var dtc: float = nb[0]
			if dtc > 0.0 and nb[2] > 0.0:
				pre = (1.0 - clampf(dtc / 0.25, 0.0, 1.0)) * (0.7 if nb[1] else 0.25) * (1.0 if int(f.stance) == 1 else 0.7)
				if pre > 0.05:
					debug["pre_brace"] += 1
			elif nb[2] <= 0.0 and dtc <= 0.0 and _miss_id != int(exc.n) * 64 + int(nb[3]) and not _has_evade(exc):
				_miss_id = int(exc.n) * 64 + int(nb[3])
				_near_miss(S, f, amp)
		# J: the dodge itself. He sees the blow coming and leans away from it in the 0.14 s before his dodge or slip beat
		var ev: Array = _next_evade(exc)
		if not ev.is_empty() and ev[0] > 0.0 and ev[0] < 0.14 and _lean_id != int(exc.n) * 64 + int(ev[1]):
			_lean_id = int(exc.n) * 64 + int(ev[1])
			_lean_away(S.T, amp)
	if exc != null and exc.A == f and not flying and not sliding and st != "down" and RenderAnim.layer("defender"):
		# J: the attacker's whiff: a blow that finds nothing (no damage, the defender gone) carries him past, off balance
		var ms: Array = _next_miss(exc)
		if not ms.is_empty() and ms[0] < 0.02 and _over_id != int(exc.n) * 64 + int(ms[1]):
			_over_id = int(exc.n) * 64 + int(ms[1])
			_over_commit(S.T, amp)
		else:
			# a dodge is the whiff of a rush: the defender is gone as the attacker arrives, and he is carried past
			var ea: Array = _next_evade(exc)
			if not ea.is_empty() and ea[0] < 0.02 and _over_id != int(exc.n) * 64 + 32 + int(ea[1]):
				_over_id = int(exc.n) * 64 + 32 + int(ea[1])
				_over_commit(S.T, amp)
	if not flying and not sliding:
		brace = maxf(brace, (1.0 - _hit_crum) * _hit_w * 0.45 + pre)
		crum = maxf(crum, _hit_crum * _hit_w * 0.5)
		free_t = maxf(free_t, 0.5 * _hit_w + 0.3 * pre)
	_hit_w = maxf(0.0, _hit_w - dt / (0.3 + 0.4 * _worn))
	_rd.w_tuck = tuck
	_rd.w_brace = brace
	_rd.w_skid = skid
	_rd.w_crumple = crum
	_rd.w_flail = flail
	# polish: the lean into acceleration while he is free, and the contact catch (a striker carried far in one tick is drawn
	# travelling to his place, not popping to it)
	var lean_t: float = 0.0
	if st == "free" or st == "locked":
		lean_t = clampf(ao.x / 9000.0, -1.0, 1.0) * 0.35 * amp
	_lean += (lean_t - _lean) * (1.0 - exp(-dt / 0.12))
	# G: banking into a turn, a burst on a dash start, a brake on a stop
	var bank_t: float = 0.0
	if (st == "free" or st == "locked") and (speed > 300.0 or _air_w > 0.3):
		bank_t = clampf(-ao.x / 9000.0, -1.0, 1.0) * 0.3 * amp
	_bank += (bank_t - _bank) * (1.0 - exp(-dt / 0.15))
	if st == "free":
		var ge: String = _gait_event(ao.x, _gait_speed, absf(vo.x))
		if ge == "burst" and S.T - _burst_t0 > 0.4:
			_burst_t0 = S.T
			debug["bursts"] += 1
		elif ge == "brake" and S.T - _brake_t0 > 0.5:
			_brake_t0 = S.T
			debug["brakes"] += 1
	_gait_speed = absf(vo.x)
	var cx: float = SimWrap.sdx(_prev_x, f.x) if _have_x else 0.0
	var pcx: float = _prev_cx
	_prev_x = f.x
	_prev_cx = cx
	_have_x = true
	var ex = S.dirS.ex
	if absf(cx) > 250.0 and ex != null and ex.A == f and not flying and not sliding and amp > 0.5 and _blow_due(ex):
		# a catch: the striker is carried far on the tick his blow lands; the body lags the anchor a little and the contact reaches that far
		_smear = clampf(-cx * m * 0.05, -10.0, 10.0)
		_smear_t0 = S.T
		debug["catches"] += 1
	_hit_free = maxf(0.0, _hit_free - dt * (1.6 - 0.8 * _worn))
	free_t = maxf(free_t, _hit_free)
	_rd_prev_state = st
	_rd_prev_slide = sliding
	_rd_prev_speed = speed if st == "launched" else _rd_prev_speed
	_rd_have = true
	var active: bool = st == "launched" or st == "down" or st == "dropped" or _rd.free > 0.02 or ((_rd.energy_over(0.03)) if RenderAnim.tick_fast else (_rd.energy() > 0.03))
	if active:
		_rd.step(dt, vl, al, free_t, amp, S.T)
	_rd.out_w = move_toward(_rd.out_w, 1.0 if active else 0.0, dt * 8.0)
	if not active and _rd.out_w <= 0.0 and _rd.energy() > 0.0:
		_rd.reset()
	if RenderAnim.debug_checks:
		debug["rd_ticks"] += 1
		debug["rd_usec"] += Time.get_ticks_usec() - t0


## Feet on the ground under them. A standing fighter on a slope (a crater wall, a rim, a heap) has one foot higher than the other:
## the pelvis follows the mean and each leg is solved to its own foot's ground (two-bone IK, the knee staying where the pose has
## it). A skid is pitched to the slope along its way. Reads the terrain only (WorldTerrain.groundY); cheap when the ground is flat
## (three reads, no solve).
func _ground_feet(S: SimState, f, dt: float) -> void:
	var st: String = f.state
	var sliding: bool = f.slide > 0.0
	# one ground read a solve; the slope reads only while he stands or slides, and cached while he stays within 3 units
	var g0: float
	if S.tick - _gf_gtick < 4 and absf(SimWrap.sdx(_gf_gx, f.x)) < 20.0:
		g0 = _gf_g0c
	else:
		g0 = WorldTerrain.groundY(S, f.x, f.z)
		_gf_g0c = g0
		_gf_gx = f.x
		_gf_gtick = S.tick
	var stand: bool = (st == "free" or st == "locked" or st == "charging") and not sliding and absf(f.y - g0) < 8.0
	var target_w: float = 0.0
	var pitch_t: float = 0.0
	if stand or sliding:
		if not (_gf_x_valid and absf(SimWrap.sdx(_gf_x, f.x)) < 3.0 and vface == _gf_face and S.tick - _gf_tick < 20):
			_gf_x_valid = true
			_gf_x = f.x
			_gf_face = vface
			_gf_tick = S.tick
			_gf_dF = WorldTerrain.groundY(S, f.x + vface * 10.0, f.z) - g0
			_gf_dB = WorldTerrain.groundY(S, f.x - vface * 10.0, f.z) - g0
			_gf_sl = (WorldTerrain.groundY(S, f.x + vface * 12.0, f.z) - WorldTerrain.groundY(S, f.x - vface * 12.0, f.z)) / 24.0
		if sliding:
			pitch_t = atan(_gf_sl) * 0.9
		elif absf(_gf_dF) > 2.5 or absf(_gf_dB) > 2.5:
			target_w = 1.0   # a gentler slope than this is under the pose's own tolerance and costs a leg solve for nothing
	if absf(target_w - _foot_w) < 0.001 and absf(pitch_t - _skid_pitch) < 0.001 and _foot_w < 0.02 and absf(_skid_pitch) < 0.01:
		_foot_shift = 0.0
		_foot_dh = Vector2.ZERO
		return
	var k: float = 1.0 - exp(-dt / 0.1)
	_foot_w += (target_w - _foot_w) * k
	_skid_pitch += (pitch_t - _skid_pitch) * (1.0 - exp(-dt / 0.08))
	if absf(_skid_pitch) > 0.01:
		var pe: int = AnimRig.index["pelvis"]
		q[pe] = q[pe] * Quaternion(Vector3(0, 0, 1), _skid_pitch)
	if _foot_w < 0.02:
		_foot_shift = 0.0
		_foot_dh = Vector2.ZERO
		return
	var ix: Dictionary = AnimRig.index
	# the leg solve runs every second tick; in between the last solve's local corrections are applied again (the pose moves little)
	if _leg_tick >= 0 and S.tick - _leg_tick == 1 and (S.tick & 1) == 1:
		hips.y += _foot_shift
		for kk in range(4):
			var bi: int = _LEG_BONES[kk]
			q[bi] = q[bi] * _leg_dq[kk]
		_leg_tick = S.tick
		return
	var q0: Array[Quaternion] = [q[16], q[17], q[19], q[20]]
	AnimPose.fk_chain(q, hips, gq, gp, LEG_CHAIN)   # only the legs and what they hang from
	var fl: int = ix["foot_l"]
	var fr: int = ix["foot_r"]
	var dhl: float = WorldTerrain.groundY(S, f.x + vface * gp[fl].x, f.z) - g0
	var dhr: float = WorldTerrain.groundY(S, f.x + vface * gp[fr].x, f.z) - g0
	_foot_dh = Vector2(dhl, dhr)
	var shift: float = clampf((dhl + dhr) * 0.5, -10.0, 10.0) * _foot_w
	_foot_shift = shift
	hips.y += shift
	for i in LEG_CHAIN:
		if i > 0:
			gp[i].y += shift
	debug["slope_frames"] += 1
	for leg in [["thigh_l", "shin_l", "foot_l", dhl], ["thigh_r", "shin_r", "foot_r", dhr]]:
		var a: int = ix[leg[0]]
		var b: int = ix[leg[1]]
		var c: int = ix[leg[2]]
		var want: float = float(leg[3]) * _foot_w - shift
		if absf(want) < 0.4:
			continue   # this foot is already where the ground is
		var tgt := Vector3(gp[c].x, gp[c].y + want, gp[c].z)
		var pole: Vector3 = gp[b]
		AnimPose.ik_limb(q, gq, gp, a, b, c, tgt, pole, -1.0, _rd.shape_key)
	if _leg_dq.size() != 4:
		_leg_dq.resize(4)
	for kk in range(4):
		_leg_dq[kk] = q0[kk].inverse() * q[_LEG_BONES[kk]]
	_leg_tick = S.tick


## The next blow the attacker throws in the running exchange: [time to contact, heavy, damage, beat index], or [] (a parried
## exchange has none). A blow just fired (up to 0.03 s ago) still counts, so a miss can be flinched at.
static func _next_blow(ex) -> Array:
	if ex.cancel:
		return []
	var best: Array = []
	var i: int = 0
	for b in ex.beats:
		if b.op == "strike" and String(b.args.a) == "A":
			var dtc: float = b.t - ex.t
			if dtc >= -0.03 and (best.is_empty() or dtc < best[0]):
				best = [dtc, _is_heavy(ex, b.args), float(b.args.get("dmg", 0.0)), i]
		i += 1
	return best


## The next dodge or slip beat of the exchange: [time to it, beat index], or [].
static func _next_evade(ex) -> Array:
	var best: Array = []
	var i: int = 0
	for b in ex.beats:
		if b.op == "dodge" or b.op == "slip":
			var dt_e: float = b.t - ex.t
			if dt_e >= 0.0 and (best.is_empty() or dt_e < best[0]):
				best = [dt_e, i]
		i += 1
	return best


## The attacker's next blow that does no damage (a whiff): [time to contact, beat index] from 0.03 s after it to 0.1 s before, or [].
static func _next_miss(ex) -> Array:
	var best: Array = []
	var i: int = 0
	for b in ex.beats:
		if b.op == "strike" and String(b.args.a) == "A" and float(b.args.get("dmg", 0.0)) <= 0.0:
			var dtc: float = b.t - ex.t
			if dtc >= -0.03 and dtc < 0.1 and (best.is_empty() or dtc < best[0]):
				best = [dtc, i]
		i += 1
	return best


## The defender's lean away from a blow he is about to dodge: head and chest back, arms flung back, the weight on the heels.
func _lean_away(T: float, amp: float) -> void:
	_lean_t0 = T
	_rd.kick(0, 8.0 * amp)
	_rd.kick(1, 7.0 * amp)
	_rd.kick(2, -3.0 * amp)
	_rd.kick(5, -3.0 * amp)
	_hit_free = minf(1.0, _hit_free + 0.25)
	_rd.out_w = 1.0
	debug["leans"] += 1


## The whiff's over-commit: the chest and head go forward after the blow, the arms with it, the body carried a step past.
func _over_commit(T: float, amp: float) -> void:
	_over_t0 = T
	_rd.kick(1, -8.0 * amp)
	_rd.kick(0, -5.0 * amp)
	_rd.kick(2, 6.0 * amp)
	_rd.kick(5, 6.0 * amp)
	_rd.kick(4, 3.0 * amp)
	_rd.kick(7, 3.0 * amp)
	_hit_free = minf(1.0, _hit_free + 0.3)
	_rd.out_w = 1.0
	debug["overcommits"] += 1


## His blow was blocked (the sim's damage event of kind guard): the arms bounce back, the chest rocks, a small step back.
func on_blocked(T: float) -> void:
	if not RenderAnim.layer("defender"):
		return
	_block_t0 = T
	var amp: float = _rd_amp()
	_rd.kick(2, -5.0 * amp)
	_rd.kick(5, -5.0 * amp)
	_rd.kick(1, 3.0 * amp)
	_rd.kick(0, 3.0 * amp)
	_rd.out_w = 1.0
	debug["blocked"] += 1


## The root offsets of the lean-away (back), the over-commit (forward) and the blocked recoil (back), decaying.
func _evade_offsets(T: float) -> float:
	var x: float = 0.0
	var a: float = _rd_amp()
	var tl: float = T - _lean_t0
	if tl >= 0.0 and tl < 0.6:
		x -= 3.0 * a * sin(minf(tl / 0.12, 1.0) * PI * 0.5) * exp(-tl / 0.3)
	var to: float = T - _over_t0
	if to >= 0.0 and to < 0.8:
		x += 7.0 * a * sin(minf(to / 0.1, 1.0) * PI * 0.5) * exp(-to / 0.25)
	var tb: float = T - _block_t0
	if tb >= 0.0 and tb < 0.5:
		x -= 4.0 * a * exp(-tb / 0.12)
	return x


## The attacker has a blow due now (from 0.03 s ago to 0.05 s ahead).
static func _blow_due(ex) -> bool:
	for b in ex.beats:
		if b.op == "chainStrike" or (b.op == "strike" and String(b.args.a) == "A"):
			var dtc: float = b.t - ex.t
			if dtc >= -0.03 and dtc <= 0.05:
				return true
	return false


static func _has_evade(ex) -> bool:
	for b in ex.beats:
		if b.op == "dodge" or b.op == "slip":
			return true
	return false


## A blow that does not land passes close: the head is pulled back and the body flinches, small, from the attacker's side.
func _near_miss(S: SimState, f, amp: float) -> void:
	var a = S.dirS.ex.A
	var d := Vector2(SimWrap.sdx(a.x, f.x) * vface, f.y - a.y)
	d = d.normalized() if d.length() > 1.0 else Vector2(-1.0, 0.0)
	_rd.hit(d.x, d.y, 0.3 * amp, 0, 0.0, 0.0)
	_hit_free = minf(1.0, _hit_free + 0.2)
	_rd.out_w = 1.0
	debug["near_miss"] += 1


func _flight_layers(T: float, f) -> void:
	if f.state != "free" or _part != "":
		return
	var tb: float = T - _burst_t0
	if tb >= 0.0 and tb < 0.22:
		_mix_pose(AnimData.pose("move.burst"), smoothstep(0.0, 0.03, tb) * (1.0 - smoothstep(0.08, 0.22, tb)) * 0.9)
	var tk: float = T - _brake_t0
	if tk >= 0.0 and tk < 0.3:
		_mix_pose(AnimData.pose("move.brake"), smoothstep(0.0, 0.04, tk) * (1.0 - smoothstep(0.1, 0.3, tk)) * 0.85)
	if absf(_bank) > 0.004:
		var ix: Dictionary = AnimRig.index
		q[ix["pelvis"]] = q[ix["pelvis"]] * Quaternion(Vector3(1, 0, 0), _bank * 0.6)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(1, 0, 0), _bank * 0.4)
	_shock_layer(T)


func _shock_layer(T: float) -> void:
	var ts: float = T - _shock_t0
	if ts >= 0.0 and ts < 1.2 and _shock_amp > 0.0:
		var e: float = exp(-ts / 0.5) * _shock_amp * _rd_amp()
		var w: float = sin(ts * TAU * 3.2)
		hips.y += 1.6 * e * w
		var s2: int = AnimRig.index["spine_2"]
		q[s2] = q[s2] * Quaternion(Vector3(0, 0, 1), 0.06 * e * cos(ts * TAU * 2.6))


func _base_lagged() -> bool:
	if _base_r.size() != AnimRig.N:
		_base_r.resize(AnimRig.N)
		var lagk: float = float(AnimData.personality.get("guard", {}).get("lag", 2.0))
		for i in range(AnimRig.N):
			_base_r[i] = 1.0 / (1.0 + lagk * AnimData.bone_lag[i])
	return true


## The guard comes up or goes down with overlap: the arms are kicked toward the new guard and settle back on their springs.
func _stance_kick(old: int, new: int) -> void:
	var g: Dictionary = AnimData.personality.get("guard", {})
	var amp: float = _rd_amp()
	var dir: Array = []
	if new == 1:
		dir = g.get("up", [6.0, 4.0])
	elif old == 1:
		dir = g.get("down", [-5.0, -3.0])
	if dir.is_empty():
		return
	_rd.kick(2, float(dir[0]) * amp)
	_rd.kick(5, float(dir[0]) * amp)
	_rd.kick(4, float(dir[1]) * amp)
	_rd.kick(7, float(dir[1]) * amp)
	_rd.out_w = 1.0
	debug["guard_kicks"] += 1


## The weight shift, the knee bounce, the heel lift and the breath of a stance, scaled by the form's tier. calm is 1 for a fighter
## standing still and falls to 0 as he moves.
func _personality_layer(T: float, stance: int, tier: int, calm: float) -> void:
	var P: Dictionary = AnimData.personality
	var st: Dictionary = P.stances[STANCES[clampi(stance, 0, 3)]]
	var tr: Dictionary = P.tiers[clampi(tier, 0, 3)]
	var amp: float = _rd_amp() * calm
	var ix: Dictionary = AnimRig.index
	var ph: float = float(slot) * 1.9
	var shp: Dictionary = AnimData.shapes.get(_rd.shape_key, {}).get("idle", {})
	var sway: float = float(st.sway) * float(tr.sway) * amp * float(shp.get("sway", 1.0))
	var hzm: float = float(shp.get("hz", 1.0))
	var s1: float = sin(T * TAU * float(st.hz) * float(tr.hz) * hzm + ph)
	var pe: int = ix["pelvis"]
	q[pe] = q[pe] * Quaternion(Vector3(1, 0, 0), s1 * 0.02 * sway)
	hips.z += s1 * 0.6 * sway
	hips.x += sin(T * TAU * float(st.hz) * float(tr.hz) * hzm * 0.7 + ph + 1.0) * 0.3 * sway
	var bn: float = float(st.bounce) * float(tr.bounce) * amp * float(shp.get("bounce", 1.0))
	var b1: float = sin(T * TAU * float(st.bounce_hz) * float(tr.hz) * hzm + ph)
	hips.y += absf(b1) * 0.45 * bn   # a hop on the toes (never a dip: the legs are posed, so a dip would sink the feet)
	var heel: float = float(st.heel) * amp * float(shp.get("heel", 1.0))
	q[ix["thigh_l"]] = q[ix["thigh_l"]] * Quaternion(Vector3(0, 0, 1), heel * maxf(0.0, b1))
	q[ix["shin_l"]] = q[ix["shin_l"]] * Quaternion(Vector3(0, 0, 1), -heel * 1.2 * maxf(0.0, b1))
	q[ix["thigh_r"]] = q[ix["thigh_r"]] * Quaternion(Vector3(0, 0, 1), heel * maxf(0.0, -b1))
	q[ix["shin_r"]] = q[ix["shin_r"]] * Quaternion(Vector3(0, 0, 1), -heel * 1.2 * maxf(0.0, -b1))
	var br: float = sin(T * TAU * 0.45 * float(tr.breath_hz) + ph) * 0.012 * float(tr.breath_amp) * float(st.breath) * amp * float(shp.get("breath", 1.0))
	q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), br)
	q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), -br * 0.5)
	# the shape's own idle: arms that drift out and in (a sweeping build), a head that glances and holds (a machine)
	var sweep: float = float(shp.get("sweep", 0.0)) * amp
	if sweep > 0.0:
		var sv: float = sin(T * TAU * 0.31 + ph) * sweep
		q[ix["upper_arm_r"]] = q[ix["upper_arm_r"]] * Quaternion(Vector3(1, 0, 0), sv)
		q[ix["upper_arm_l"]] = q[ix["upper_arm_l"]] * Quaternion(Vector3(1, 0, 0), -sv)
	var servo: float = float(shp.get("servo", 0.0)) * amp
	if servo > 0.0:
		var cyc: float = T / 2.6 + float(slot) * 0.37
		var tt: float = cyc - floorf(cyc)
		var gl: float = smoothstep(0.0, 0.04, tt) * (1.0 - smoothstep(0.5, 0.54, tt))
		var sgn: float = 1.0 if (_hash(int(floorf(cyc)), slot, 17) & 1) == 0 else -1.0
		q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 1, 0), servo * 0.1 * gl * sgn)
	debug["personality"] += 1


## A turn-around is a step: the weight dips, one foot swings through, the hips twist toward the new side and the shoulders against
## it, over 0.22 s from the moment the visual facing flipped (the view turns through front-on over the same time).
func _turn_layer(T: float) -> void:
	var tp: Dictionary = AnimData.personality.get("turn", {})
	var dur: float = float(tp.get("dur", 0.22))
	var tau: float = T - _turn_t0
	if tau < 0.0 or tau >= dur:
		return
	var u: float = tau / dur
	var s: float = sin(PI * u) * _rd_amp()
	var ix: Dictionary = AnimRig.index
	hips.y -= float(tp.get("dip", 1.4)) * s
	var sw: float = float(tp.get("swing", 0.5)) * s
	q[ix["thigh_r"]] = q[ix["thigh_r"]] * Quaternion(Vector3(0, 0, 1), sw)
	q[ix["shin_r"]] = q[ix["shin_r"]] * Quaternion(Vector3(0, 0, 1), -sw * 1.2)
	q[ix["thigh_l"]] = q[ix["thigh_l"]] * Quaternion(Vector3(0, 0, 1), -sw * 0.4)
	var tw: float = float(tp.get("twist", 0.35)) * s * (1.0 - u) * _turn_dir
	var pe: int = ix["pelvis"]
	q[pe] = q[pe] * Quaternion(Vector3(0, 1, 0), tw)
	q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 1, 0), -tw * 0.6)
	debug["turn_steps"] += 1


## What a change of speed along the facing is: a dash start (a hard push from nearly still) or a brake (a hard slowdown from a run).
## ax the acceleration along the facing (u/s^2), prev and now the speeds before and after (u/s).
static func _gait_event(ax: float, prev: float, now: float) -> String:
	if ax > 15000.0 and prev < 250.0 and now > prev:
		return "burst"
	if ax < -9000.0 and prev > 500.0 and now < prev:
		return "brake"
	return ""


## The winner's beat after the KO: 1 standing spent, 2 looking over the wreckage, 3 the end (held or a raised fist).
static func _win_phase(ko_t: float, _id: String) -> int:
	var w: Dictionary = AnimData.winner
	var t0: float = float(w.get("start", 0.8))
	if ko_t < t0 + float(w.get("stand", 1.0)):
		return 1
	if ko_t < t0 + float(w.get("stand", 1.0)) + float(w.get("survey", 2.5)):
		return 2
	return 3


## How the winner ends: "hold" the survey or "victory" (emote.victory), by his shape key (a data choice, not code).
func _win_end(roster_id: String) -> String:
	var ends: Dictionary = AnimData.winner.get("end", {})
	var key: String = String(AnimRagdoll.shape_of.get(roster_id, AnimRagdoll.shape_of.get("default", "")))
	return String(ends.get(key, ends.get("default", "hold")))


## The survey: the head and neck sweep slowly across the scene, the chest heaves; only the winner, only after the KO.
func _win_layer(S: SimState, f, T: float) -> void:
	if S.game.ko == null or is_same(S.game.ko, f) or f.state != "free":
		return
	var w: Dictionary = AnimData.winner
	var t0: float = float(w.get("start", 0.8)) + float(w.get("stand", 1.0))
	var tau: float = S.game.koT - t0
	var amp: float = _rd_amp()
	var ix: Dictionary = AnimRig.index
	var heave: float = sin(T * TAU * 0.9) * 0.05 * amp
	q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), heave)
	if tau >= 0.0 and tau < float(w.get("survey", 2.5)):
		var u: float = tau / float(w.get("survey", 2.5))
		var yaw: float = sin(u * TAU) * float(w.get("yaw", 0.8)) * smoothstep(0.0, 0.15, u) * amp
		q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 1, 0), yaw * 0.6)
		q[ix["neck"]] = q[ix["neck"]] * Quaternion(Vector3(0, 1, 0), yaw * 0.4)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 1, 0), yaw * 0.1)
		debug["survey"] += 1


func _wound_read(f) -> void:
	if f.wd == null:
		return
	var at: float = float(f.wd.stageAt[2])
	var tot: float = 0.0
	for r in range(4):
		tot += float(f.wear[r])
	_worn = clampf(tot / (4.0 * at) * 1.6, 0.0, 1.0)
	_brinkp = SimWounds.brinkProgress(f)
	_arm_broken = int(f.stage[2]) == 3
	_leg_broken = int(f.stage[3]) == 3


## Heavy breathing from the average wear (faster and deeper as it rises, the shoulders heaving, the head heavy) and a
## stagger from the brink (a slow irregular sway of the pelvis and a little give in the hips). Sim time only, so it replays.
func _wear_motion(f, T: float) -> void:
	if f.state == "launched" or f.state == "down" or f.state == "dropped":
		return
	var ix: Dictionary = AnimRig.index
	var br: float = sin(T * TAU * (0.8 + 1.4 * _worn) + slot * 1.9)
	var amp: float = 0.02 + 0.08 * _worn
	var s2: int = ix["spine_2"]
	var hd: int = ix["head"]
	q[s2] = q[s2] * Quaternion(Vector3(0, 0, 1), br * amp)
	q[hd] = q[hd] * Quaternion(Vector3(0, 0, 1), -br * amp * 0.5 + 0.05 * _worn)
	var heave: float = br * 0.06 * _worn
	var cr: int = ix["clavicle_r"]
	var cl: int = ix["clavicle_l"]
	q[cr] = q[cr] * Quaternion(Vector3(1, 0, 0), -heave)
	q[cl] = q[cl] * Quaternion(Vector3(1, 0, 0), heave)
	var ps: float = smoothstep(0.45, 1.0, _brinkp)
	if ps > 0.0:
		var sw: float = 0.6 * sin(T * 1.7 + slot * 2.3) + 0.4 * sin(T * 2.9 + slot)
		var sw2: float = sin(T * 2.3 + slot * 1.1 + 1.0)
		var pe: int = ix["pelvis"]
		q[pe] = q[pe] * Quaternion(Vector3(1, 0, 0), ps * 0.07 * sw) * Quaternion(Vector3(0, 0, 1), ps * 0.04 * sw2)
		hips.x += ps * 2.0 * sw


## A broken arm hangs (the arm's bones go to wound.arm_limp, the hand slack) and a broken leg is favoured (the leg's bones and
## part of the pelvis go to wound.leg_favour, with a dip on each step when moving). Light in the air, strong on the ground.
func _wound_limbs(f, T: float) -> void:
	var ix: Dictionary = AnimRig.index
	var calm: bool = f.state != "launched" and f.state != "down" and f.state != "dropped"
	if _arm_broken:
		var lw: float = 0.92 if calm else 0.5
		var sfx: String = "r" if _hang_right else "l"
		var lp: AnimPose = AnimData.pose("wound.arm_limp", not _hang_right)
		for nm in ["upper_arm_", "forearm_", "hand_", "fingers_"]:
			var i: int = ix[nm + sfx]
			q[i] = q[i].slerp(lp.q[i], lw)
		if _hang_right:
			curl.y = lerpf(curl.y, lp.curl.y, lw)
		else:
			curl.x = lerpf(curl.x, lp.curl.x, lw)
	if _leg_broken:
		var lf: float = (0.85 if _part == "" else 0.5) if calm else 0.3
		var sf2: String = "r" if _leg_right else "l"
		var fp: AnimPose = AnimData.pose("wound.leg_favour", not _leg_right)
		for nm2 in ["thigh_", "shin_", "foot_"]:
			var i2: int = ix[nm2 + sf2]
			q[i2] = q[i2].slerp(fp.q[i2], lf)
		var pe: int = ix["pelvis"]
		q[pe] = q[pe].slerp(fp.q[pe], lf * 0.5)
		hips.z += fp.hips.z * lf * 0.7
		if calm and absf(f.vx) > 60.0 and _part == "":
			hips.y -= 2.0 * lf * maxf(0.0, sin(T * TAU * 1.6 + slot))


## The elapsed ticks of the running transformation, or -1 when it is over. full and short play inside the sim's pause, whose
## own ticks are the clock (S.pause.left counts them down); live has none and runs on sim time.
func _transform_layer(S: SimState, T: float) -> void:
	var v: String = String(_form.version)
	var spec: Dictionary = AnimData.forms[v]
	var total: int = int(spec.gather) + int(spec["break"]) + int(spec.settle)
	var e: float
	if v == "live":
		e = (T - float(_form.t0)) * 60.0
	elif S.pause.left > 0 and S.pause.actor == slot:
		e = float(total - S.pause.left)
	else:
		e = -1.0 if T > float(_form.t0) + 0.05 else 0.0
	if e < 0.0 or e >= float(total):
		_form = {}
		return
	_form_pose(spec, e, v == "live")


## The pose layer at `e` ticks into the transformation (the part tools test without a match).
func _form_pose(spec: Dictionary, e: float, live: bool) -> void:
	var g: float = float(spec.gather)
	var b: float = float(spec["break"])
	var s_: float = float(spec.settle)
	var hold: float = float(spec.hold)
	var fp: Dictionary = AnimData.form_poses
	if e < g:
		# the gather: compress (a live one is only a flinch inward)
		var u: float = e / g
		_mix_pose(AnimData.pose(String(fp.gather)), smoothstep(0.0, 1.0, u) * (0.6 if live else 1.0))
	elif e < g + b:
		# the break: one snap, the new pose locks on in this frame and the silhouette changes here and nowhere else
		var pb: AnimPose = AnimData.pose(String(fp["break"]))
		_set_pose(pb)
		var ub: float = (e - g) / b
		# a few ticks of overshoot past the lock, then the break pose holds
		var ov: float = sin(PI * clampf(ub * 4.0, 0.0, 1.0)) * 0.1
		AnimPose.mix(q, AnimData.pose(String(fp.settle)).q, clampf(smoothstep(0.4, 1.0, ub) - ov, 0.0, 1.0))
	else:
		# the settle: the new pose holds for `hold` ticks, then eases back into the fight (live: the upper body holds while he
		# drifts back, so it fades from the first tick)
		var ps: AnimPose = AnimData.pose(String(fp.settle))
		_set_pose(ps)
		var es: float = e - g - b
		var w: float = 1.0 - smoothstep(hold, s_, es)
		# back toward what he is doing
		for i in range(AnimRig.N):
			q[i] = _base[i].slerp(ps.q[i], w)
		hips = _base_hips.lerp(ps.hips, w)
		curl = _base_curl.lerp(ps.curl, w)


func _beam_layer(S: SimState, f, T: float) -> void:
	cast = {}
	if f.beamCharge != null:
		var p: float = clampf((T - float(f.beamCharge)) / 0.8, 0.0, 1.0)
		var cid: String = _cast_id("charge")
		_mix_pose(AnimData.pose(cid), smoothstep(0.0, 0.35, p))
		_aim_arms(_aim_angle(S, f, null), smoothstep(0.2, 0.6, p))
		cast = {"state": "charge", "pose": cid, "w": smoothstep(0.0, 0.35, p), "bone": _cast_bone()}
		return
	for b in S.beams:
		# 0.4: the beam's age when its tail leaves the hand (render/core/beam_view.gd:275-278, tail_at); move it there, move it here
		if b.A == f and b.t < b.life and not (RenderAnim.won_follow and b.t > 0.4 and S.T - b.t <= _won_T and S.T - _won_T < 3.0):   # (the struggle's beams: born before the win)
			var on_after: bool = RenderAnim.won_follow and not _won.is_empty() and not b.clashing   # (the beam that runs on after the blast)
			if on_after:
				_won_beam(S)
			if b.clashing and S.game.clash == null and not _won.is_empty():
				continue   # the struggle he won has gone off: its beam lies in the list through the freeze, a hair under its life, and the hand is _won_layer's now
			var held: bool = RenderAnim.beam_hand and b.clashing and S.game.clash != null and DirBeam.burstOn() or on_after   # in a struggle that ends in a blast the hand stays out as long as the beam pours from it
			var bwt: float = 1.0 if held else 1.0 - smoothstep(0.55, 0.95, b.t)
			var fid: String = _cast_id("fire")
			# the right stick's beam (docs/animation/stick-class.md): the snap-beam is a short beam (its own pose, which goes with the beam's short life), and the others are cast along the aim they were latched at:
			# up and down at 45 degrees and behind him each have a pose of their own, mixed in by how near the beam's line is to theirs; what is left of the angle is the arms' turn, as before
			var alpha: float = _aim_angle(S, f, b)
			var mixed: Array = []   # the poses mixed over the plain one by the aim, [id, share]
			if RenderAnim.beam_aim_poses:
				var sid: String = _cast_aim_id("snap") if (b.get("snap") == true or b.life < SNAP_LIFE) else ""
				if sid != "":
					fid = sid
					bwt = 1.0 - smoothstep(0.5 * b.life, b.life + 0.05, b.t)
				_mix_pose(AnimData.pose(fid), bwt)
				if sid == "":
					var ang: float = atan2(float(b.uy), float(b.ux) * vface)   # the beam's line in the body frame, the whole circle (0 forward, positive up)
					var up_id: String = _cast_aim_id("fire_up")
					var dn_id: String = _cast_aim_id("fire_down")
					var bk_id: String = _cast_aim_id("fire_back")
					var wb: float = smoothstep(1.3, 2.4, absf(ang)) if bk_id != "" else 0.0
					var wu: float = smoothstep(0.1, AIM_STEP, ang) * (1.0 - wb) if up_id != "" else 0.0
					var wd: float = smoothstep(0.1, AIM_STEP, -ang) * (1.0 - wb) if dn_id != "" else 0.0
					if wu > 0.001:
						_mix_pose(AnimData.pose(up_id), bwt * wu)
					if wd > 0.001:
						_mix_pose(AnimData.pose(dn_id), bwt * wd)
					if wb > 0.001:
						_mix_pose(AnimData.pose(bk_id), bwt * wb)
					alpha = (alpha - AIM_STEP * (wu - wd)) * (1.0 - wb)
					mixed = [[up_id, wu], [dn_id, wd], [bk_id, wb]]
				else:
					alpha = 0.0   # a snap is thrown flat from the shoulder
			else:
				_mix_pose(AnimData.pose(fid), bwt)
			_aim_arms(alpha, bwt)
			cast = {"state": "fire", "pose": fid, "w": bwt, "bone": _cast_bone()}
			_fired = {"pose": fid, "alpha": alpha, "mixed": mixed} if held else {}
			return
	_won_layer(S, f)


var _fired: Dictionary = {}             # the pose and the aim of the struggle's beam as last drawn, for _won_layer

## He won a struggle with its blast (the cue beam_end, source burst, text time; the actor): the hand that fired stays out through the freeze and won_ticks after, and comes down over
## won_out_ticks (data/anim/struggle.json).
func on_beam_won(S: SimState) -> void:
	if not RenderAnim.beam_hand or _fired.is_empty():
		return
	_won = {"t0": S.T, "tick": S.tick, "pose": _fired.pose, "alpha": _fired.alpha, "mixed": _fired.mixed, "rest": [false, false]}
	_won_T = S.T
	debug["beam_won"] = int(debug.get("beam_won", 0)) + 1


## A new press brings it down, or a stick let go and moved again; a stick he still holds from the struggle doesn't. So does anything that takes his body (a blow, a launch, an exchange).
## A press lasts one tick, so he is solved on every tick while the hand is out (solve's on twos), not on every second one.
func _won_layer(S: SimState, f) -> void:
	if _won.is_empty():
		return
	var n: float = (S.T - float(_won.t0)) / SimConst.DT   # live ticks: the freeze doesn't count
	var stay: float = float(AnimData.struggle.get("won_ticks", 0.0))
	var out: float = maxf(float(AnimData.struggle.get("won_out_ticks", 0.0)), 1.0)
	if RenderAnim.won_follow:   # (down 2 ticks after the last tick his beam ran; none after the blast: at once)
		stay = float(_won.get("end", 0.0)) + 1.0
		out = 7.0   # (down within 8 ticks, 4 pictures of a 30 a second film, of the beam's end)
	var kept: bool = RenderAnim.won_follow and f.state == "locked"   # (the director may still hold him after the blast)
	if n < -0.5 or n >= stay + out or (f.state != "free" and not kept) or f.rush != null or (not kept and S.dirS.ex != null and S.tick > int(_won.tick) and (S.dirS.ex.A == f or S.dirS.ex.D == f)):
		_won = {}
		return
	var i = f.input
	if i != null and n > 0.5:   # (from the first live tick: in the freeze nobody's input is read, and what lies there is the blast tick's own press)
		var pressed: bool = i.light or i.heavy or i.sig or i.special != 0 or i.taunt != 0 or i.context or i.transform or i.guardPress or i.dodge or i.powerPress or i.rsStart
		var moving: Array = [maxf(absf(i.mx), absf(i.my)) > 0.3, i.rsHeld]
		for k in range(2):
			if not moving[k]:
				_won.rest[k] = true
			elif _won.rest[k]:
				pressed = true
		if pressed:
			_won = {}
			return
	var w: float = 1.0 - smoothstep(stay, stay + out, n)
	_mix_pose(AnimData.pose(String(_won.pose)), w)
	for m in _won.mixed:   # aimed up, down or behind him, as he fired
		if float(m[1]) > 0.001:
			_mix_pose(AnimData.pose(String(m[0])), w * float(m[1]))
	_aim_arms(float(_won.alpha), w)
	debug["won_w"] = w
	var kick: float = sin(PI * clampf((n - stay) / 8.0, 0.0, 1.0)) if RenderAnim.won_follow else 0.0
	if kick > 0.001:   # the recoil: the hand is thrown back toward the shoulder as it starts down
		_mix_pose(AnimData.pose(_cast_id("charge")), 0.4 * kick)


## A beam of his is still running after the struggle he won.
func _won_beam(S: SimState) -> void:
	if _won.is_empty():
		return
	_won["end"] = (S.T - float(_won.t0)) / SimConst.DT


## The fighter's own casting pose for a beam (data/anim/pair_live.json `roles.<fighter>.beam`: `charge` and `fire` pose ids, `bone` the firing hand): the generic closed-fist pair (beam.charge, beam.fire) when
## he has none. A beam is cast with ONE hand, open or closed, drawn back to the shoulder and thrown out; there is never anything held in it, between the hands or at the hip (Legal's franchise rule).
func _cast_id(state: String) -> String:
	var id: String = String(_en_role("beam").get(state, ""))
	return id if id != "" and AnimData.pose_exists(id) else "beam." + state


## An aim pose of the fighter's cast (data/anim/pair_live.json `roles.<fighter>.beam`: `fire_up`, `fire_down`, `fire_back` and `snap`, the right stick's beam): its id, or "" when he has none, and the beam is cast as ever.
func _cast_aim_id(state: String) -> String:
	var id: String = String(_en_role("beam").get(state, ""))
	return id if id != "" and AnimData.pose_exists(id) else ""


const SNAP_LIFE: float = 0.25   # a beam shorter than this is the snap-beam (8 ticks); the sim may also say so with a `snap` field on the beam
const AIM_STEP: float = 0.785   # the up and down poses are cast at 45 degrees

func _cast_bone() -> String:
	return String(_en_role("beam").get("bone", "hand_r"))


## Where the beam leaves the body, for VFX (model space, root offset included; Vector3.ZERO when no beam is being cast): the heel of the palm for the Protagonist, the fist for the Anti-hero.
func cast_origin() -> Vector3:
	return socket(String(cast.bone)) if not cast.is_empty() else Vector3.ZERO


## The angle the signature is aimed at, in the body frame (0 forward, positive up): the beam's own direction once it is fired, the
## opponent's direction while it charges.
func _aim_angle(S: SimState, f, b) -> float:
	if b != null:
		return clampf(atan2(float(b.uy), float(b.ux) * vface), -1.2, 1.2)
	var opp = _opponent(S, f)
	if opp == null:
		return 0.0
	var dx: float = absf(SimWrap.sdx(f.x, opp.x))
	return clampf(atan2((opp.y + 55.0) - (f.y + 55.0), maxf(dx, 40.0)), -1.2, 1.2)


## Both arms (and a little of the chest) turn to the aim: a beam is thrown along its line, not along the pose's fixed forward.
func _aim_arms(alpha: float, w: float) -> void:
	if not RenderAnim.layer("aim") or w <= 0.001:
		return
	var a: float = alpha * w * _rd_amp()
	var ix: Dictionary = AnimRig.index
	# the turn is shortened until neither upper arm is past its limit (homework 4: a cast pose's arm turned to a steep aim was pulled 77 degrees by the last pass: an arm that snaps)
	var base_l: Quaternion = q[ix["upper_arm_l"]]
	var base_r: Quaternion = q[ix["upper_arm_r"]]
	var sc: float = 1.0
	for it in range(6):
		var qa := Quaternion(Vector3(0, 0, 1), a * sc)
		q[ix["upper_arm_l"]] = base_l * qa
		q[ix["upper_arm_r"]] = base_r * qa
		var el: Vector2 = AnimJoints.ball_excess(q, ix["upper_arm_l"], _rd.shape_key) if AnimJoints.ik_limits else Vector2.ZERO
		var er: Vector2 = AnimJoints.ball_excess(q, ix["upper_arm_r"], _rd.shape_key) if AnimJoints.ik_limits else Vector2.ZERO
		if el.x + el.y + er.x + er.y <= 0.02:
			break
		sc *= 0.7
	q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), a * 0.25)
	debug["aims"] += 1


## The head looks at the opponent: up or down by where his head is, smoothed, in an exchange or when he is near (overhaul unit D).
func _look_tick(S: SimState, f, dt: float) -> void:
	# once per sim tick (so a replay shows the same head); the target is re-aimed every third tick, the smoothing is linear
	if (S.tick + slot) % 3 == 0:
		var opp = _opponent(S, f)
		var t: float = 0.0
		var st: String = f.state
		if opp != null and st != "launched" and st != "down" and st != "dropped" and not (f.beamCharge != null):
			var dxo: float = SimWrap.sdx(f.x, opp.x) * vface
			if dxo > 10.0 and dxo < 1200.0:
				t = clampf(atan2(opp.y - f.y, maxf(dxo, 40.0)), -0.7, 0.7) * 0.8
		_look_target = t
	_look += (_look_target - _look) * clampf(dt * 8.0, 0.0, 1.0)


func _look_at(S: SimState, f, dt: float) -> void:
	if _tg_mode:
		_target_gaze()   # (a seat in Pile-On with the kept target on looks where its target is: _seat_target)
		return
	if absf(_look) > 0.004:
		var a: float = _look * _rd_amp()
		var ix: Dictionary = AnimRig.index
		q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 0, 1), a * 0.55)
		q[ix["neck"]] = q[ix["neck"]] * Quaternion(Vector3(0, 0, 1), a * 0.3)
		q[ix["spine_2"]] = q[ix["spine_2"]] * Quaternion(Vector3(0, 0, 1), a * 0.1)


## Hit reactions with variety (docs/animation/hit-reactions.md; data/anim/reactions.json). Each blow picks a variant by its weight (the force), the way it came (front or back, and whether it lifts him, drives him down or is level) and the
## body part it hit, and never the one the last blow picked; the pick is a hash of the tick, the slot and the hit's number, so a replay draws the same. `""` for no variant (a guarded blow, no data, the switch off): the generic flinch plays alone.
func _pick_reaction(region: String, front: bool, force: float, d: Vector2, h: int, kind: String) -> String:
	var R: Dictionary = AnimData.reactions
	if R.is_empty() or not RenderAnim.hit_variants or kind == "guard":
		return ""
	var wc: String = _rv_weight(force, R)
	var vert: String = "up" if d.y > 0.35 else ("down" if d.y < -0.35 else "level")
	var dir: String = "front" if front else "back"
	var cands: Array = []
	for v in R.variants:
		if not _rv_has(v.weight, wc) or not _rv_has(v.region, region) or not _rv_has(v.dir, dir) or not _rv_has(v.vert, vert):
			continue
		cands.append(String(v.id))
	if cands.is_empty():
		return ""
	if cands.size() > 1:
		cands.erase(_rv_last)   # never the one the last blow picked
	var id: String = String(cands[((h >> 12) & 0xFFFF) % cands.size()])
	_rv_last = id
	return id


static func _rv_weight(force: float, R: Dictionary) -> String:
	return "light" if force < float(R.get("light_max", 0.5)) else ("medium" if force < float(R.get("medium_max", 1.0)) else "heavy")


static func _rv_has(list: Array, v: String) -> bool:
	return list.has("any") or list.has(v)


func _rv_row(id: String) -> Dictionary:
	for v in AnimData.reactions.get("variants", []):
		if String(v.id) == id:
			return v
	return {}


## One variant's bone turns on the body, in its own envelope, scaled by the blow. Pitch (z) is in the away-from-the-blow frame (a blow from behind mirrors it); yaw (y) and roll (x) take a side from the blow's own draw.
func _apply_reaction_variant(row: Dictionary, r: Dictionary, tau: float) -> void:
	var R: Dictionary = AnimData.reactions
	var att: float = maxf(float(R.get("attack", 0.05)), 0.05)
	var dur: float = float(row.dur)
	if tau >= dur:
		return
	var e: float = smoothstep(0.0, att, tau) * (1.0 - smoothstep(att + float(row.get("hold", 0.1)), dur, tau))
	if e <= 0.001:
		return
	var sc: float = lerpf(0.6, 1.2, clampf(float(r.f) / 1.5, 0.0, 1.0)) * clampf(float(r.amp) + 0.3, 0.5, 1.2) * (1.0 + 0.3 * _worn) * (0.6 if RenderAnim.reduced_motion else 1.0)
	var k: float = e * sc
	var ps: float = 1.0 if bool(r.front) else -1.0
	var us: float = 1.0 if float(r.u) >= 0.0 else -1.0
	var ix: Dictionary = AnimRig.index
	var bones: Dictionary = row.get("bones", {})
	for bn in bones:
		var a: Array = bones[bn]
		q[ix[String(bn)]] = q[ix[String(bn)]] * (Quaternion(Vector3(1, 0, 0), float(a[0]) * k * us) * Quaternion(Vector3(0, 1, 0), float(a[1]) * k * us) * Quaternion(Vector3(0, 0, 1), float(a[2]) * k * ps))
	hips.y -= float(row.get("hips", 0.0)) * k
	var pid: String = String(row.get("pose", ""))
	if pid != "" and AnimData.pose_exists(pid):
		_mix_pose(AnimData.pose(pid), float(row.get("pose_w", 0.5)) * k)
	var rdx: float = float(r.get("dx", -1.0 if bool(r.front) else 1.0))
	_recoil_x += rdx * (float(row.get("dx", 1.0)) - 1.0) * float(r.f) * 3.0 * exp(-tau / 0.09)
	debug["reaction_variants"] = int(debug.get("reaction_variants", 0)) + 1


## The recovery after a variant: the body getting itself back (a nod, a shake of the head, a breath), by the blow's weight; ramps of 0.1 s or more.
func _apply_reaction_recovery(r: Dictionary, tau: float) -> void:
	var R: Dictionary = AnimData.reactions
	var wc: String = String(r.get("wc", "light"))
	for rec in R.get("recover", []):
		if not _rv_has(rec.weight, wc):
			continue
		var tt: float = tau - float(rec.start)
		var dur: float = float(rec.dur)
		if tt < 0.0 or tt >= dur:
			return
		var e: float = smoothstep(0.0, 0.12, tt) * (1.0 - smoothstep(maxf(dur - 0.15, 0.13), dur, tt))
		var k: float = e * (0.6 if RenderAnim.reduced_motion else 1.0) * clampf(float(r.amp) + 0.3, 0.5, 1.2)
		var us: float = 1.0 if float(r.u) >= 0.0 else -1.0
		var ix: Dictionary = AnimRig.index
		var bones: Dictionary = rec.get("bones", {})
		for bn in bones:
			var a: Array = bones[bn]
			q[ix[String(bn)]] = q[ix[String(bn)]] * (Quaternion(Vector3(1, 0, 0), float(a[0]) * k * us) * Quaternion(Vector3(0, 1, 0), float(a[1]) * k * us) * Quaternion(Vector3(0, 0, 1), float(a[2]) * k))
		hips.y -= float(rec.get("hips", 0.0)) * k
		var sh: float = float(rec.get("shake", 0.0))
		if sh > 0.0:
			q[ix["head"]] = q[ix["head"]] * Quaternion(Vector3(0, 1, 0), sh * sin(tt * TAU * 3.5) * k * us)
		debug["reaction_recoveries"] = int(debug.get("reaction_recoveries", 0)) + 1
		return


func _reaction_layer(T: float) -> void:
	var keep: Array = []
	for r in _reacts:
		var tau: float = T - float(r.t0)
		var amp: float = float(r.amp)
		var hg: float = float(r.get("hang", 0.0))   # a held hit's flinch hangs at its peak for the length of the attacker's pin, then lets go (the tenth round's "the flinch hangs for a beat")
		if tau < 0.0 or tau > float(r.get("life", 0.7)) + hg:
			if tau < 0.0:
				keep.append(r)
			continue
		keep.append(r)
		var rf: float = float(r.get("f", amp))
		var rdx: float = float(r.get("dx", -1.0 if bool(r.front) else 1.0))
		var rdy: float = float(r.get("dy", 0.0))
		var wk: float = 1.0 + 0.5 * _worn
		_recoil_x += rdx * rf * 7.0 * wk * smoothstep(0.0, 0.02, tau) * exp(-tau / 0.07)
		_recoil_y += rdy * rf * 4.0 * smoothstep(0.0, 0.02, tau) * exp(-tau / 0.08)
		if rf > 0.8:
			# a heavy blow staggers him: a quick sway after the push
			_recoil_x += rdx * rf * 2.5 * sin(tau * TAU * 3.0) * exp(-tau / 0.25)
		var bk: float = 1.0   # how much of the generic flinch a variant leaves
		var vid: String = String(r.get("var", ""))
		if vid != "":
			var vrow: Dictionary = _rv_row(vid)
			if not vrow.is_empty():
				bk = float(vrow.get("base", 1.0))
				_apply_reaction_variant(vrow, r, tau)
				if is_same(r, _reacts.back()):
					_apply_reaction_recovery(r, tau)
		var tw: float = tau
		if hg > 0.0 and tau >= 0.12:
			tw = 0.12 if tau < 0.12 + hg else tau - hg
		var w: float = amp * smoothstep(0.0, 0.05, tw) * (1.0 - smoothstep(0.12, 0.12 + 0.3 * amp, tw))
		if w <= 0.001:
			continue
		if String(r.get("kind", "")) == "guard":
			# a guarded blow: forearms up and rocked back, no wound wave
			_mix_pose(AnimData.pose("def.guard_hit"), w * 0.85)
			continue
		var pose_id: String = "react.flinch_f" if bool(r.front) else "react.flinch_b"
		if String(r.region) == "core":
			pose_id = "react.fold" if amp > 0.7 else pose_id
		_mix_pose(AnimData.pose(pose_id), w * (0.55 if RenderAnim.ragdoll_enabled else 0.7) * bk)
		var add_id: String = "react." + String(r.region)
		if AnimData.pose_exists(add_id):
			AnimPose.add(q, AnimData.pose(add_id).q, w * bk)
		# a damped wave up the spine
		var ix: Dictionary = AnimRig.index
		for pair in [["spine_1", 0.0], ["spine_2", 0.05], ["neck", 0.1], ["head", 0.15]]:
			var b2: int = ix[pair[0]]
			var ph: float = sin((tau - float(pair[1])) * 50.0) * exp(-(tau) * 9.0) * amp * 0.12
			q[b2] = q[b2] * Quaternion(Vector3(0, 0, 1), ph * (1.0 if bool(r.front) else -1.0))
	_reacts = keep


## Follow-through (docs/animation/secondary-motion.md; data/anim/secondary.json): the head, the upper back and the forearms lag the body and swing past on every change of its velocity and on every blow. One tick of the springs; the angles are applied in `_follow_apply`.
func _follow_tick(S: SimState, f, dt: float, frozen: bool) -> void:
	if not RenderAnim.tick_fast:
		_follow_tick_ref(S, f, dt, frozen)
		return
	var D: Dictionary = AnimData.secondary
	if D.is_empty() or not RenderAnim.secondary_motion:
		for i in range(_fw_x.size()):
			_fw_x[i] = 0.0
			_fw_v[i] = 0.0
		_fw_have = false
		return
	var vw := Vector2(f.vx * vface, f.vy)
	var dv := Vector2.ZERO
	if _fw_have and f.state != "intro":
		dv = vw - _fw_vw
	_fw_vw = vw
	_fw_have = true
	_fw_read(D)
	var kx: float = clampf(dv.x / _fw_ref0, -1.0, 1.0)
	var ky: float = clampf(dv.y / _fw_ref1, -1.0, 1.0)
	var sc: float = _fw_scale * (0.5 if RenderAnim.reduced_motion else 1.0)
	var dm: float = _fw_damp
	var h_all: float = dt * (0.1 if frozen else 1.0)
	var n: int = 2
	var h: float = h_all / float(n)
	for i in range(_fw_n):
		_fw_v[i] += (kx * _fw_gx[i] + ky * _fw_gy[i]) * sc
		for _s in range(n):
			var a: float = -_fw_stiff[i] * _fw_x[i] - _fw_dmp[i] * dm * _fw_v[i]
			_fw_v[i] += a * h
			_fw_x[i] += _fw_v[i] * h
		var cl: float = clampf(_fw_x[i], -_fw_max[i], _fw_max[i])
		if cl != _fw_x[i]:
			_fw_v[i] = 0.0   # at its bound the part stops there
		_fw_x[i] = cl


## The follow-through data as flat arrays for this fighter, read again only when the data or the fighter changes.
func _fw_read(D: Dictionary) -> void:
	if is_same(_fw_src, D) and _fw_fid == _fid:
		return
	_fw_src = D
	_fw_fid = _fid
	var ref: Array = D.dv_ref
	_fw_ref0 = float(ref[0])
	_fw_ref1 = float(ref[1])
	var FP: Dictionary = D.get("fighters", {}).get(_fid, {})
	_fw_scale = float(FP.get("scale", 1.0))
	_fw_damp = float(FP.get("damp", 1.0))
	_fw_force_ref = float(D.hit.force_ref)
	var parts: Dictionary = D.parts
	var names: Array = parts.keys()
	_fw_n = names.size()
	_fw_gx = []
	_fw_gy = []
	_fw_stiff = []
	_fw_dmp = []
	_fw_max = []
	_fw_hit = []
	_fw_bone = []
	_fw_arm = []
	for nm in names:
		var P: Dictionary = parts[nm]
		_fw_gx.append(float(P.gx))
		_fw_gy.append(float(P.gy))
		_fw_stiff.append(float(P.stiff))
		_fw_dmp.append(float(P.damp))
		_fw_max.append(float(P.max))
		_fw_hit.append(float(P.hit))
		_fw_bone.append(AnimRig.index[String(nm)])
		_fw_arm.append(String(nm).begins_with("forearm"))


## A blow sets the loose parts swinging, away from it: `front` is a blow from the front, the force the sim's.
func _follow_kick(front: bool, force: float) -> void:
	if not RenderAnim.tick_fast:
		_follow_kick_ref(front, force)
		return
	var D: Dictionary = AnimData.secondary
	if D.is_empty() or not RenderAnim.secondary_motion:
		return
	_fw_read(D)
	var sc: float = _fw_scale * (0.5 if RenderAnim.reduced_motion else 1.0) * clampf(force / _fw_force_ref, 0.2, 1.5)
	var pf: float = 1.0 if front else -1.0
	for i in range(_fw_n):
		_fw_v[i] += _fw_hit[i] * sc * pf


func _follow_apply() -> void:
	if not RenderAnim.tick_fast:
		_follow_apply_ref()
		return
	var D: Dictionary = AnimData.secondary
	if D.is_empty() or not RenderAnim.secondary_motion:
		return
	_fw_read(D)
	if _fw_n > _fw_x.size():
		return   # a part the arrays do not hold
	for i in range(_fw_n):
		if absf(_fw_x[i]) < 0.0005:
			continue
		var bi: int = _fw_bone[i]
		var ik_keep: float = 1.0 - clampf(_ci_w, 0.0, 1.0) if _fw_arm[i] else 1.0   # a striking arm is on its contact solve: it keeps its target
		q[bi] = q[bi] * Quaternion(Vector3(0, 0, 1), _fw_x[i] * ik_keep)
	debug["fw_head"] = _fw_x[0]
	debug["fw_arm"] = _fw_x[2]


## The sash and pack chains, one step per sim tick (never per frame, so a replay shows the same cloth): driven by the velocity along
## the way he faces, the acceleration, and a flutter at speed (overhaul unit D); frozen ticks run at a tenth.
const _SPRING_STIFF: Array = [40.0, 60.0, 90.0, 60.0, 90.0]
const _SPRING_GOAL: Array = [0.5, 1.0, 0.8, 1.0, 0.8]


func _spring_tick(S: SimState, f, dt: float, frozen: bool) -> void:
	if not RenderAnim.tick_fast:
		_spring_tick_ref(S, f, dt, frozen)
		return
	var m: float = vface
	var vw := Vector2(f.vx * m, f.vy) if not (f.state == "intro" and RenderAnim.intro_poses) else Vector2.ZERO   # no wind in the opening
	var aw := Vector2.ZERO
	if _sp_have:
		aw = (vw - _sp_vw) / maxf(dt, 0.0001)
	_sp_vw = vw
	_sp_have = true
	var h_all: float = dt * (0.1 if frozen else 1.0)
	var sp_n: float = clampf(vw.length() / 1600.0, 0.0, 1.0)
	var flutter: float = 0.12 * sp_n * (0.35 if RenderAnim.reduced_motion else 1.0) * (1.0 if RenderAnim.layer("cloth") else 0.0)
	var ov: float = 1.0 if RenderAnim.layer("cloth") else 0.0
	var target: float = -clampf(vw.x / 1600.0, -1.0, 1.0) * 0.9 - clampf(aw.x / 12000.0, -1.0, 1.0) * 0.5 * ov - clampf(-vw.y / 2400.0, 0.0, 1.0) * 0.6 * ov
	var n: int = 2
	var h: float = h_all / float(n)
	for kx in range(5):
		# each spring's goal is the same on both half steps: worked out once
		var goal: float = target * _SPRING_GOAL[kx] + flutter * sin(S.T * TAU * 4.5 + float(kx) * 1.3 + float(slot))
		var stiff: float = _SPRING_STIFF[kx]
		for _s in range(n):
			var a: float = -stiff * (_sx[kx] - goal) - 5.0 * _sv[kx]
			_sv[kx] += a * h
			_sx[kx] += _sv[kx] * h


## The cloth and follow-through ticks as they were before their tables were made (`--no-tick-fast`; the bench's before, and what `_test_tick_fast` compares them with).
func _spring_tick_ref(S: SimState, f, dt: float, frozen: bool) -> void:
	var m: float = vface
	var vw := Vector2(f.vx * m, f.vy) if not (f.state == "intro" and RenderAnim.intro_poses) else Vector2.ZERO   # no wind in the opening
	var aw := Vector2.ZERO
	if _sp_have:
		aw = (vw - _sp_vw) / maxf(dt, 0.0001)
	_sp_vw = vw
	_sp_have = true
	var h_all: float = dt * (0.1 if frozen else 1.0)
	var sp_n: float = clampf(vw.length() / 1600.0, 0.0, 1.0)
	var flutter: float = 0.12 * sp_n * (0.35 if RenderAnim.reduced_motion else 1.0) * (1.0 if RenderAnim.layer("cloth") else 0.0)
	var ov: float = 1.0 if RenderAnim.layer("cloth") else 0.0
	var target: float = -clampf(vw.x / 1600.0, -1.0, 1.0) * 0.9 - clampf(aw.x / 12000.0, -1.0, 1.0) * 0.5 * ov - clampf(-vw.y / 2400.0, 0.0, 1.0) * 0.6 * ov
	var n: int = 2
	var h: float = h_all / float(n)
	for _s in range(n):
		for kx in range(5):
			var stiff: float = [40.0, 60.0, 90.0, 60.0, 90.0][kx]
			var damp: float = 5.0
			var goal: float = target * [0.5, 1.0, 0.8, 1.0, 0.8][kx] + flutter * sin(S.T * TAU * 4.5 + float(kx) * 1.3 + float(slot))
			var a: float = -stiff * (_sx[kx] - goal) - damp * _sv[kx]
			_sv[kx] += a * h
			_sx[kx] += _sv[kx] * h


func _follow_tick_ref(S: SimState, f, dt: float, frozen: bool) -> void:
	var D: Dictionary = AnimData.secondary
	if D.is_empty() or not RenderAnim.secondary_motion:
		for i in range(_fw_x.size()):
			_fw_x[i] = 0.0
			_fw_v[i] = 0.0
		_fw_have = false
		return
	var vw := Vector2(f.vx * vface, f.vy)
	var dv := Vector2.ZERO
	if _fw_have and f.state != "intro":
		dv = vw - _fw_vw
	_fw_vw = vw
	_fw_have = true
	var ref: Array = D.dv_ref
	var kx: float = clampf(dv.x / float(ref[0]), -1.0, 1.0)
	var ky: float = clampf(dv.y / float(ref[1]), -1.0, 1.0)
	var FP: Dictionary = D.get("fighters", {}).get(_fid, {})
	var sc: float = float(FP.get("scale", 1.0)) * (0.5 if RenderAnim.reduced_motion else 1.0)
	var dm: float = float(FP.get("damp", 1.0))
	var h_all: float = dt * (0.1 if frozen else 1.0)
	var parts: Dictionary = D.parts
	var names: Array = parts.keys()
	var n: int = 2
	var h: float = h_all / float(n)
	for i in range(names.size()):
		var P: Dictionary = parts[names[i]]
		_fw_v[i] += (kx * float(P.gx) + ky * float(P.gy)) * sc
		for _s in range(n):
			var a: float = -float(P.stiff) * _fw_x[i] - float(P.damp) * dm * _fw_v[i]
			_fw_v[i] += a * h
			_fw_x[i] += _fw_v[i] * h
		var cl: float = clampf(_fw_x[i], -float(P.max), float(P.max))
		if cl != _fw_x[i]:
			_fw_v[i] = 0.0   # at its bound the part stops there
		_fw_x[i] = cl


func _follow_kick_ref(front: bool, force: float) -> void:
	var D: Dictionary = AnimData.secondary
	if D.is_empty() or not RenderAnim.secondary_motion:
		return
	var FP: Dictionary = D.get("fighters", {}).get(_fid, {})
	var sc: float = float(FP.get("scale", 1.0)) * (0.5 if RenderAnim.reduced_motion else 1.0) * clampf(force / float(D.hit.force_ref), 0.2, 1.5)
	var pf: float = 1.0 if front else -1.0
	var parts: Dictionary = D.parts
	var names: Array = parts.keys()
	for i in range(names.size()):
		_fw_v[i] += float(parts[names[i]].hit) * sc * pf


func _follow_apply_ref() -> void:
	var D: Dictionary = AnimData.secondary
	if D.is_empty() or not RenderAnim.secondary_motion:
		return
	var names: Array = D.parts.keys()
	if names.size() > _fw_x.size():
		return   # a part the arrays do not hold
	var ix: Dictionary = AnimRig.index
	for i in range(names.size()):
		if absf(_fw_x[i]) < 0.0005:
			continue
		var bi: int = ix[String(names[i])]
		var ik_keep: float = 1.0 - clampf(_ci_w, 0.0, 1.0) if String(names[i]).begins_with("forearm") else 1.0   # a striking arm is on its contact solve: it keeps its target
		q[bi] = q[bi] * Quaternion(Vector3(0, 0, 1), _fw_x[i] * ik_keep)
	debug["fw_head"] = _fw_x[0]
	debug["fw_arm"] = _fw_x[2]



func _springs(f) -> void:
	for kx in range(5):
		var bi: int = _spring_bones[kx]
		q[bi] = q[bi] * Quaternion(Vector3(0, 0, 1), clampf(_sx[kx], -0.9, 0.9))
