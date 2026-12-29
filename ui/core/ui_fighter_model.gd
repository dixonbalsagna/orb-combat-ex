class_name UiFighterModel
extends RefCounted
## What the HUD knows about one fighter: a view model, folded from events and patched from sim state. It is the only
## input the plate, crown and silhouette draw from. It never writes anywhere, draws no random numbers, and holds no
## numeric health: regions are stages, and the optional `wear` is used only to animate a smooth thinning.

const BEAT_RAMP := 0.1   # seconds for the beat ring to go on or off (RL-248: at least 0.1)

var slot: int = 0
var id: String = "default"         # readout profile id ("protagonist", "anti_hero", "empress", "cyborg", or a placeholder)
var profile: Dictionary = {}
var name: String = ""
var title: String = ""
var aura: Color = Color("#8fd6ff")    # the lane colour in use: the fighter's own, or a colour-blind preset's (UiLook.lane)
var aura_raw: Color = Color("#8fd6ff")  # the fighter's own aura, as the sim sent it
var ai: bool = false
var left_side: bool = true         # which side's column it lives in

var regions: Array = ["head", "core", "arms", "legs"]
var stage: Dictionary = {}         # region -> 0..3 (the stage that is DRAWN; for a masked Anti-hero, the front)
var true_stage: Dictionary = {}    # region -> 0..3 (the real stage; differs from `stage` only while a Pride mask holds)
var internal_stage: int = 0        # the Protagonist's internal (scald) wear on the core, 0..3
var wear: Dictionary = {}          # region -> 0..100 or -1 when unknown (optional, for smooth thinning only)
var region_age: Dictionary = {}    # region -> seconds since its drawn stage last changed (animation)
var region_dir: Dictionary = {}    # region -> +1 worsened, -1 mended, 0 none
var brink: bool = false
var horde_stage: int = 0   # a Pile-On seat's body now (DirHorde.stage, read each tick): 0 over half, 1 half or less, 2 a quarter or less (the plate says WEARING DOWN), 3 last legs (NEARLY BEATEN); 0 outside a Pile-On
var brink_age: float = 0.0
var pride_holds: bool = false      # Anti-hero: the Proud front is up, battered penalties are withheld
var shame: int = 0                 # Anti-hero shame stacks, 0..3
var unrestrained: bool = false     # Anti-hero after Drop the Act
var facade_age: float = 99.0       # seconds since the Proud front cracked (animation)

var stance_mask: int = 0           # the held stance buttons (the intent's stanceMask: LB 1, RB 2, RT 4, LT 8; 0 martial arts)
var stance_armed: float = 0.0      # an armed stance (Full touch: a tap arms it for the next blow): the share of its 90 ticks left, 0 when none or held. The host patches it from Controls' state
var teach: String = ""              # beam_teach: a line the legend says for a moment (Hold for a beam, Needs energy, fire back), with the actions whose glyphs go beside it
var teach_acts: Array = []
var teach_left: float = 0.0
var teach_hold: float = 0.0   # seconds the teaching line now up cannot be replaced by another (the behind-you hint stays still for its time)
var beat_rows: Array = []           # struggle_teach: while one of the first three beam struggles of a match is on, the rows that say what to press on the beat ({acts, label}); empty otherwise
var in_beam_left: float = 0.0       # the beam trial: seconds the plate's IN THE BEAM chip stays (set by each beam_touch and beam_inside; sim time)
var trial_push: String = ""         # the beam trial: how this fighter pushes in this struggle, "stick" or "face", from the push_mode cue ("" until told)
var beat_stage: int = 0             # the beam trial: 0 while the count-in's practice pulses run, 1 after (the legend redraws on it)
var push_mode: String = "stick"    # the player's beam-struggle push (the option struggle_push: stick, the right stick, or face, the face buttons; the HUD keeps it)
var beat_hold: float = 0.0          # seconds the beat ring is still wanted lit (set by each beat: BEAT_LIT, or longer when the next beat is near, so it stays lit across beats)
var beat_gap_t: float = 99.0        # seconds since the last beat
var beat_ring: float = 0.0          # the ring's opacity, 0 to 1, moved by a ramp (BEAT_RAMP) toward lit or not lit
var beat_steady: bool = false       # Reduce flashing: the ring holds steady for the whole struggle, with no change per beat (the HUD keeps it from the option)
var stance_kind_t: float = 99.0    # seconds since the stance (stance_kind) last changed (the legend and the prompt row show for 3 s)
var stance_kind: int = 0           # the stance the badge shows (UiStance: 0 martial, 1 defensive, 2 energy, 3 charging, 4 manoeuvre)
var beats: Array = []              # seconds to contact of each pending blow that will land on THIS fighter (the beat ring; UiSimBridge.beat_windows)
var stance: int = 0                # 0 press, 1 guard, 2 dodge, 3 escape (the sim's AGGRESSIVE..ESCAPE order)
var tier: int = 1                  # 1..4, shown as pips
var momentum: float = 0.0          # 0..100, the fill toward the next tier (a partial pip, never a number)
var charge: float = 60.0           # 0..100
var sig_cost: float = 45.0
var charging: bool = false
var flung: bool = false            # thrown, or sliding after it (the sim's "launched"): the prompt row gives way to the body
var skid: String = ""              # in a skid whose ways out are open: "open" (LT would dig), "dig" (it is digging), else "" (the list then reads that one row)
var practice: bool = false         # the player in Combat's practice thrower: only LT works, so the list is that one row
var frozen: bool = false             # a hit's freeze holds the fight (the sim's own stop): the plates do not change sides in it
var floored: bool = false          # down, dropped or juggled: with flung, the states in which the body lies out wide (the control list keeps further off)
var ego_name: String = "respect"
var ego: float = 0.0               # 0..100
var heat_stage: int = 0            # Protagonist: 0 cool, 1 heated, 2 simmering, 3 boiling
var boil_flash: float = 0.0        # seconds left of a boil-over flash
var revision: int = 0              # Empress: the current revision (a plain numeral on her silhouette)
var patch_region: String = ""      # Empress: the region a real revision last mended (drawn with a patch mark)
var chip_station: int = 0          # Cyborg: which of the rail's stations the chip is at
var chip_stage: int = 0            # Cyborg: 0 whole, 1 scratched, 2 cracked, 3 split
var hatch_open: bool = false
var hatch_t: float = 0.0

var hidden: bool = false           # this fighter is hiding
var lost_trail: bool = false       # the opponent has lost the trail to this fighter (shown on the hunter's plate)
var parry_t: float = -1.0          # >= 0 while a parry window is open: seconds elapsed
var parry_dur: float = 0.0
var chain_t: float = -1.0
var chain_dur: float = 0.0
var chain_n: int = 0
var crown_a: float = 0.0           # the transient crown's opacity, 0..1: it pops on an event and fades back
var crown_hold: float = 0.0        # seconds of full opacity still to go
var flash_up: bool = false         # Rendering says a head flash is up on this fighter (the always-on crown dims under it)
var cue: float = 99.0              # seconds since the last grunt cue (drives the voice-burst mark)
var cue_intensity: int = 1
var cinematic: String = ""         # "" or the kind of respected cinematic this fighter is in
var ko: bool = false
var out: bool = false              # cross_end (2v2): knocked out for the match while his team fights on (the sim's `ko` event with `over` false)
var device: String = "kbd"          # the family of the device that last sent input for this slot: kbd, xbox, ps, switch, deck, generic
var ack_result: String = ""         # the last press-acknowledged result (a small mark for a moment)
var ack_t: float = 99.0
var press_ack_kind: String = ""        # the last press the director did not turn into a blow: refused, energy, held, lapsed, empty (a cell with no move) or stunned (pressed in a stun)
var press_ack_cell: String = ""        # ... and which face button it was (x, y, a or b)
var press_ack_t: float = 99.0          # seconds since
var charge_cell: String = ""           # the wind-up of a medium (y) or a heavy (b) now: which face button (the director's `windup` cue)
var charge_t: float = 99.0             # seconds since it started
var charge_dur: float = 0.0            # its length in seconds (12 or 28 ticks)
const STAGE_STALE := 15.0   # seconds a charge stage stays up with no cue to change or clear it
var cstage: int = 0                    # the stick charge's stage now (Encounter's `stick_stage` cue, k), 0 for none; shown as a digit on the stick's glyph (docs/ui/charge-stages.md section 8)
var cstage_of: int = 0                  # how many stages this charge has (the cue's n)
var cstage_capped: bool = false         # it stopped rising at what the energy pays (the cue's source `capped`)
var cstage_t: float = 0.0
var cstage_beam: bool = false          # the charge began with Energy held: a beam, not a blow (full_sign's words)
var rs_held: bool = false              # the right stick is held, as the sim reads it this tick (full_sign: no chip once it is let go)
var rs_spent := false   # a beam left on this hold of the stick
var charge_on: bool = false
var launcher_known: bool = false       # the director says whether this fighter's launcher is ready or resting (patch keys launcher_ready and launcher_rest_left): the plate's LAUNCH or RESTING mark
var launcher_ready: bool = false
var launcher_rest_total: float = 40.0  # the rest's length in seconds, from the director's data (patch key launcher_rest_total; 40 today, 30 later): the ring round the resting mark fills over it
var launcher_rest_left: float = 0.0    # seconds of rest left, kept for a reader that wants it; the HUD shows no countdown
var last_hit_kind: String = ""         # the last blow that marked this body (damage event `kind`: light, medium, heavy, blast, beam, guard ...)
var last_hit_mode: String = ""         # ... and its `mode` (brawl_light, brawl_medium or brawl_heavy on a kind-blast hit)
var blow_kind: String = ""              # the last blow the director threw by this fighter (the blow cue's text: light, medium, heavy, bolt, blast, release)
var blow_t: float = 99.0                # seconds since it (the plate's weight chip names it for BLOW_HOLD)
var open_left: float = 0.0              # seconds this fighter is open after a miss (the miss cue's n, in ticks, over 60): OPEN on his plate
var punish_left: float = 0.0            # seconds the rival is open to this fighter (he is the target of a miss): the medium's glyph is lit
var land_kind: String = ""              # how this fighter's last bolt or blast landed (energy_land's source: hit, guard, armour, miss)
var land_t: float = 99.0
var run_n: int = 0                      # the run of unanswered blows on this fighter (the blow cue's run, 0 to run_to)
var run_to: int = 4
var run_t: float = 99.0
var flurry_dots: int = 0                # the flurry's blows by this fighter in the current burst, for X's ring of dots (0 to 10)
var flurry_t: float = 99.0
var gauge_full: bool = false           # the rival's run of unanswered blows is full (4 of 4) and this fighter's launcher is ready: B lights with the word LAUNCH (the HUD derives it; docs/ui/launch-teaching.md)
var launcher_open: bool = false        # this fighter may launch the staggered rival now (the `launcher_open` cue): B's glyph is lit
var parry_clean: float = 0.0        # retired (timing presses are gone): always 0
var you_label: String = ""           # YOU (or P1 and P2) for a human fighter, "" for an AI: set by the HUD, shown on the plate
var no_tag: bool = false             # no tag at all: a friend who left a Pile-On, whose place nobody takes
var net_tag: String = ""             # a network match's tag instead (YOU, FRIEND, or CPU once the friend has gone); "" everywhere else
var weight: String = "light"         # the sticky attack weight, "light" or "heavy" (Game Design R9); the plate and the stance ring show it
var weight_fallback_t: float = 99.0  # seconds since a heavy fell back to light for lack of Charge (a mark shows for 1.5 s)
var sig_queued: bool = false         # a signature is queued as an intent: the director fires it at its next opening
var sig_funded: bool = false         # queued and the fighter has the Charge: the 180-tick cap is running
var sig_cap_t: float = 0.0           # seconds the cap has run (it pauses while charging and in a cinematic); the ring shows it counting down from 3 s
var sig_note: String = ""            # how the last signature intent ended: "fired", "cancelled", "expired" or "fallback"
var sig_note_t: float = 99.0         # seconds since it ended (a brief mark)
var stance_flash_t: float = 99.0     # seconds since the stance changed (the stance chip pulses, so a rival's change is seen)
var avail: Dictionary = {"transform": false, "special": false}   # actions that can be used now (so their prompt shows only then)
var hold: Dictionary = {"transform": 0.0, "special": 0.0}        # hold progress 0..1 (the hold ring)
var energy: bool = false            # the energy mode is on now (the mode control is held, or latched on a toggle): the plate shows the blast variants and a mark
var recipe: Dictionary = {}         # the mix of the last presses {light, heavy, sig, energy} (SimPressRead.classify's mix_long) when the host provides it; nothing draws it yet
var last_stand_left: float = 0.0    # seconds of the last stand's free signature still open (0 when none): from last_stand_ready, and the sim's own count when the bridge patches it
var last_stand_dur: float = 20.0    # the window's full length, for the ring
var form_free: bool = true          # the fighter can take a ready form now (no exchange, not out; the sim's own condition, from the bridge). True until told otherwise
var form_cue_left: float = 0.0      # RESERVED for Controls' parked 45-tick "Transforming" cue (act.formCueLeft, ticks): the ring slot in UiFormPrompt. Not read yet
var form_shown: bool = false        # the HUD is showing the big form-ready chip for this fighter (the legend and the prompt row then drop their own Transform entry)
var form_loud: bool = false         # a form is ready and free but the big chip has no room: the prompt row's chip shows whatever the prompts option says
var stance_prompt_t: float = 99.0   # seconds since the stance changed or the match began (the stance prompt shows for 3 s)


func setup(p_slot: int, p_id: String, p_name: String = "") -> void:
	slot = p_slot
	id = p_id
	profile = UiData.profile(p_id)
	regions = (profile.get("regions", ["head", "core", "arms", "legs"]) as Array).duplicate()
	ego_name = str(profile.get("ego", "respect"))
	sig_cost = float(profile.get("sig_cost", 45))
	name = UiData.display_name(p_name if p_name != "" else p_id.to_upper())   # the name a player sees (the id stays the key)
	left_side = p_slot == 0
	reset_wounds()


func reset_wounds() -> void:
	for r in regions:
		stage[r] = 0
		true_stage[r] = 0
		wear[r] = -1.0
		region_age[r] = 99.0
		region_dir[r] = 0
	internal_stage = 0
	brink = false
	brink_age = 0.0
	pride_holds = bool(profile.get("withhold_until_pride_breaks", false))
	shame = 0
	unrestrained = false
	facade_age = 99.0
	heat_stage = 0
	boil_flash = 0.0
	crown_a = 0.0
	crown_hold = 0.0
	flash_up = false
	revision = 0
	patch_region = ""
	chip_station = 0
	chip_stage = 0
	hatch_open = false
	ko = false
	out = false
	beat_rows = []
	trial_push = ""
	beat_hold = 0.0
	beat_gap_t = 99.0
	beat_ring = 0.0
	in_beam_left = 0.0
	stance_prompt_t = 0.0
	ack_t = 99.0
	press_ack_kind = ""
	press_ack_cell = ""
	press_ack_t = 99.0
	charge_cell = ""
	charge_t = 99.0
	charge_dur = 0.0
	charge_on = false
	cstage = 0
	cstage_of = 0
	cstage_capped = false
	cstage_t = 0.0
	cstage_beam = false
	rs_held = false
	blow_kind = ""
	blow_t = 99.0
	open_left = 0.0
	punish_left = 0.0
	land_kind = ""
	land_t = 99.0
	run_n = 0
	run_t = 99.0
	flurry_dots = 0
	flurry_t = 99.0
	launcher_open = false
	launcher_known = false
	launcher_ready = false
	launcher_rest_left = 0.0
	last_hit_kind = ""
	last_hit_mode = ""
	parry_clean = 0.0
	weight = "light"
	weight_fallback_t = 99.0
	sig_queued = false
	sig_funded = false
	sig_cap_t = 0.0
	sig_note = ""
	sig_note_t = 99.0
	stance_flash_t = 99.0
	avail = {"transform": false, "special": false}
	hold = {"transform": 0.0, "special": 0.0}
	last_stand_left = 0.0
	stance_mask = 0
	stance_kind = 0
	stance_kind_t = 99.0
	stance_armed = 0.0
	beats = []
	energy = false
	recipe = {}
	form_free = true
	form_cue_left = 0.0
	form_shown = false
	form_loud = false


func has_region(r: String) -> bool:
	return stage.has(r)


func worst_stage() -> int:
	var w := 0
	for r in regions:
		if r != "mantle":
			w = maxi(w, int(stage[r]))
	return w


## The opposite of the crown's smooth thinning: a stage from an optional wear value (0..100), for a mock or a sim that gives wear.
static func stage_from_wear(w: float) -> int:
	if w >= UiLook.STAGE_BROKEN_AT:
		return 3
	if w >= UiLook.STAGE_BATTERED_AT:
		return 2
	if w >= UiLook.STAGE_BRUISED_AT:
		return 1
	return 0


## Pop the crown: rise, hold for `hold` seconds, fall. A second pop while it shows extends the hold, never shortens it.
func pop(hold: float) -> void:
	crown_hold = maxf(crown_hold, hold)


## A hit marks its region (the silhouette flashes it). It does not pop the crown: the crown owns wear, and wear is a stage change.
func mark_hit(region: String) -> void:
	if region != "" and stage.has(region):
		region_age[region] = 0.0
		region_dir[region] = 1


## `dt` is real time (what is only drawn: the crown, the wear rings, the brink and facade clocks); `sim_dt` is fight time (the windows, the
## prompts' clocks and the signature's cap), which is 0 while the sim is paused. -1 means the same as dt.
func advance(dt: float, sim_dt: float = -1.0) -> void:
	var sdt: float = dt if sim_dt < 0.0 else sim_dt
	if crown_hold > 0.0:
		crown_a = move_toward(crown_a, 1.0, dt / UiLook.CROWN_ATTACK)
		crown_hold = maxf(0.0, crown_hold - dt)
	else:
		crown_a = move_toward(crown_a, 0.0, dt / UiLook.CROWN_RELEASE)
	for r in regions:
		region_age[r] = float(region_age[r]) + dt
	brink_age += dt
	facade_age += dt
	ack_t += sdt
	press_ack_t += sdt
	charge_t += sdt
	if charge_on and charge_t > maxf(charge_dur * 2.0, 1.5):
		charge_on = false   # an end cue that never came: the ring does not stay up
	if cstage > 0:
		cstage_t = 0.0 if rs_held else cstage_t + sdt   # a held stick's stage is never stale
		if cstage_t > STAGE_STALE:
			cstage = 0   # a release or refusal cue that never came: the digit does not stay up
			cstage_of = 0
			cstage_capped = false
	stance_prompt_t += sdt
	weight_fallback_t += sdt
	blow_t += sdt
	land_t += sdt
	run_t += sdt
	flurry_t += sdt
	if flurry_t > 0.6:
		flurry_dots = 0
	if run_t > 2.5:
		run_n = 0
	open_left = maxf(0.0, open_left - sdt)
	punish_left = maxf(0.0, punish_left - sdt)
	sig_note_t += sdt
	stance_flash_t += sdt
	stance_kind_t += sdt
	beat_gap_t += sdt
	beat_hold = maxf(0.0, beat_hold - sdt)
	in_beam_left = maxf(0.0, in_beam_left - sdt)
	var ring_to: float = 1.0 if (not beat_rows.is_empty() and (beat_steady or beat_hold > 0.0)) else 0.0
	beat_ring = move_toward(beat_ring, ring_to, sdt / BEAT_RAMP)   # a ramp of 0.1 s, the shortest Legal allows (RL-248): never a hard blink
	teach_hold = maxf(0.0, teach_hold - sdt)
	if teach_left > 0.0:
		teach_left = maxf(0.0, teach_left - sdt)
		if teach_left <= 0.0:
			teach = ""
			teach_acts = []
	if last_stand_left > 0.0:
		last_stand_left = maxf(0.0, last_stand_left - sdt)   # a host that patches the sim's own count (the bridge) overwrites this every tick
	# The signature's cap (180 ticks, 3 s) runs while the intent is funded and the director's clock is running.
	if sig_queued and sig_funded and not charging and cinematic == "":
		sig_cap_t = minf(3.0, sig_cap_t + sdt)
	boil_flash = maxf(0.0, boil_flash - dt)
	cue += dt
	if parry_t >= 0.0:
		parry_t += sdt
		if parry_t > maxf(parry_dur, UiLook.WINDOW_MIN_SHOWN):
			parry_t = -1.0
	if chain_t >= 0.0:
		chain_t += sdt
		if chain_t > maxf(chain_dur, UiLook.WINDOW_MIN_SHOWN):
			chain_t = -1.0
	if hatch_open:
		hatch_t += sdt
