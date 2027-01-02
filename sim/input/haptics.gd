class_name SimHaptics
extends RefCounted
## The pulses a pad or a phone gives (docs/controls/haptics.md): what a cue from the sim asks for and the host plays.
## Pure functions over data: no engine call, no clock, no state, no RNG. The host (render/core/main.gd) calls `plan` and plays the steps
## it returns (`Input.start_joy_vibration`, `Input.vibrate_handheld`), the later ones on host timers; nothing here reads or writes the
## sim, the replay or the hash, and a pulse is never the only cue (UI's chip, Audio's sound and the fighters' own bodies say the same).
##
## The numbers are `haptics` in data/input/timing.json. For each kind (see KINDS) there are two lists of STEPS, `pad` and `handheld`:
##   a pad step {at, weak, strong, ms}: `at` milliseconds after the request, the two motors (`weak` the high-frequency one, `strong` the
##     low, each 0 to 1) and `ms` its length;
##   a phone step {at, ms}.
## Global numbers: `minGapMs` (a second request for the same slot inside it is dropped), `padMinMs` and `handheldMinMs` (the shortest
## pulse the hardware can feel: a motor needs about 20 to 40 ms to spin up, so a shorter request is lengthened to this, never dropped,
## and never passed as 0, which Godot reads as "for as long as it can"), `scaleMin` (see SCALE) and `padMinStrength` (a motor below this
## is not felt, so a scaled step is raised to it). A kind may carry its own `gapMs`: the least time between two of that kind for one
## slot, so a mashed button or a steady beat can never make the pad buzz without a break. Absent, these defaults stand.
## The feel of each shape is Audio's (docs/audio/launch-and-tug.md); the hardware floors and the rate limits are Controls'.
##
## SCALE. `plan` and `steps` take a scale from 0 to 1 (the struggle's share, the clinch's grip): a pad step's motors are multiplied by
## scaleMin + (1 - scaleMin) * scale and raised to padMinStrength; a phone, which has no strength, gets a shorter pulse the same way (never
## under handheldMinMs). A scale of 1 is the data as written.
## MAPPING. `requests` turns a sim cue into who feels what, from the cue's own fields (no state but the firer's slot, which the host keeps
## from the beam struggle's first cue).

const DEFAULTS: Dictionary = {
	# The strike stick's charge ladder (pitch 1): a tick, a knock, a thud as each rung is reached. Each has a low motor in it, so none is the brake's tick.
	"ladder_1": {
		"pad": [{"at": 0, "weak": 0.35, "strong": 0.15, "ms": 20}],
		"handheld": [{"at": 0, "ms": 12}],
		"gapMs": 120,
	},
	"ladder_2": {
		"pad": [{"at": 0, "weak": 0.3, "strong": 0.45, "ms": 25}],
		"handheld": [{"at": 0, "ms": 22}],
		"gapMs": 120,
	},
	"ladder_3": {
		"pad": [{"at": 0, "weak": 0.25, "strong": 0.8, "ms": 45}, {"at": 70, "weak": 0.2, "strong": 0.3, "ms": 25}],
		"handheld": [{"at": 0, "ms": 40}, {"at": 70, "ms": 15}],
		"gapMs": 160,
	},
	# The throw of a charged strike or beam (docs/controls/beam-aim-feel.md section 5): one low push, then a short roll-off, on the low motor with only a trace of the high one.
	# Soft and chunky: nothing brighter than a thud, so the lift of the thumb is answered by weight, not a buzz. The thrower only; scaled by the charge reached.
	"release_thump": {
		"pad": [{"at": 0, "weak": 0.1, "strong": 0.65, "ms": 40}, {"at": 55, "weak": 0.0, "strong": 0.25, "ms": 30}],
		"handheld": [{"at": 0, "ms": 30}, {"at": 55, "ms": 14}],
		"gapMs": 160,
	},
	# The stick's full send (docs/controls/full-send-haptic.md; Encounter's stick_full_send cue): the top-stage payoff, a held stick strike sent at a full B's share. The heaviest thing the pad does:
	# a slam on the low motor with a bite of the high one, a roll-off, then a settle, all inside the 160 ms every kind keeps. The sender only (the one sent has launch_felt). Scaled by the family (the slam 1.0).
	"full_send": {
		"pad": [{"at": 0, "weak": 0.3, "strong": 1.0, "ms": 60}, {"at": 65, "weak": 0.0, "strong": 0.55, "ms": 45}, {"at": 115, "weak": 0.0, "strong": 0.25, "ms": 40}],
		"handheld": [{"at": 0, "ms": 60}, {"at": 65, "ms": 28}],
		"gapMs": 400,
	},
	# Orb's 2026-10-05 picks, the five that were missing (docs/controls/impact-haptics.md; switches.hapticImpact). Soft and low, none brighter than a thud; every one has its own gap so a brawl
	# never buzzes. A landed blow, felt by the one who landed it, scaled by the blow's strength.
	"blow_land": {
		"pad": [{"at": 0, "weak": 0.15, "strong": 0.6, "ms": 30}],
		"handheld": [{"at": 0, "ms": 23}],
		"gapMs": 90,
	},
	# A blow taken: the same weight, lower and a little longer, felt by the one it hit.
	"hit_taken": {
		"pad": [{"at": 0, "weak": 0.1, "strong": 0.7, "ms": 40}],
		"handheld": [{"at": 0, "ms": 29}],
		"gapMs": 90,
	},
	# A close: an attack carries the fighter across the gap. One short surge on both motors. `follows`: a buffered press throws a Pile-On lunge on the tick after the last blow landed, inside the slot gap,
	# so the surge waits out what is left of the gap (80 ms at most) instead of being dropped.
	"close_surge": {
		"pad": [{"at": 0, "weak": 0.3, "strong": 0.25, "ms": 40}],
		"handheld": [{"at": 0, "ms": 24}],
		"gapMs": 200,
		"follows": true,
	},
	# Sent flying: the launched fighter's own pad. A heavy push, then a roll-off.
	"launch_felt": {
		"pad": [{"at": 0, "weak": 0.2, "strong": 0.8, "ms": 80}, {"at": 100, "weak": 0.0, "strong": 0.4, "ms": 60}],
		"handheld": [{"at": 0, "ms": 42}, {"at": 100, "ms": 18}],
		"gapMs": 300,
	},
	# Touchdown after a launch: a thud with a short tail, scaled by the speed it came down at.
	"landing_thud": {
		"pad": [{"at": 0, "weak": 0.1, "strong": 0.65, "ms": 50}, {"at": 70, "weak": 0.0, "strong": 0.25, "ms": 30}],
		"handheld": [{"at": 0, "ms": 34}, {"at": 70, "ms": 16}],
		"gapMs": 200,
	},
	# A building breaks (it falls): both pads, two low pushes, scaled by its height. Over inside 160 ms like every kind.
	"building_break": {
		"pad": [{"at": 0, "weak": 0.2, "strong": 0.6, "ms": 70}, {"at": 90, "weak": 0.0, "strong": 0.4, "ms": 70}],
		"handheld": [{"at": 0, "ms": 45}, {"at": 90, "ms": 40}],
		"gapMs": 600,
	},
	# A sent body meets a building's face (sim/core/meet.gd's building_hit; docs/controls/meet-rumble.md). Four for the one who IS the body, four for the one who sent it: the same rhythm,
	# the sender's at about half the weight and on the low motor only. Through: a crash, then the roll of going on. Embed: the heaviest, one long slam that stops dead. Bounce: a knock and its
	# echo. Stop: one dull thud. The body's kinds `override` the slot gap (the body's own impact beats the building_break of the same tick); the sender's never do (a hit they take comes first).
	"meet_through": {
		"pad": [{"at": 0, "weak": 0.2, "strong": 0.85, "ms": 40}, {"at": 55, "weak": 0.0, "strong": 0.5, "ms": 50}],
		"handheld": [{"at": 0, "ms": 34}, {"at": 55, "ms": 22}],
		"gapMs": 220,
		"overrides": true,
	},
	"meet_embed": {
		"pad": [{"at": 0, "weak": 0.25, "strong": 1.0, "ms": 110}],
		"handheld": [{"at": 0, "ms": 75}],
		"gapMs": 300,
		"overrides": true,
	},
	"meet_bounce": {
		"pad": [{"at": 0, "weak": 0.15, "strong": 0.75, "ms": 35}, {"at": 90, "weak": 0.0, "strong": 0.4, "ms": 30}],
		"handheld": [{"at": 0, "ms": 30}, {"at": 90, "ms": 16}],
		"gapMs": 220,
		"overrides": true,
	},
	"meet_stop": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.55, "ms": 55}],
		"handheld": [{"at": 0, "ms": 37}],
		"gapMs": 220,
		"overrides": true,
	},
	"sent_through": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.45, "ms": 30}, {"at": 55, "weak": 0.0, "strong": 0.25, "ms": 35}],
		"handheld": [{"at": 0, "ms": 16}, {"at": 55, "ms": 11}],
		"gapMs": 220,
	},
	"sent_embed": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.55, "ms": 80}],
		"handheld": [{"at": 0, "ms": 43}],
		"gapMs": 300,
	},
	"sent_bounce": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.38, "ms": 25}, {"at": 90, "weak": 0.0, "strong": 0.2, "ms": 25}],
		"handheld": [{"at": 0, "ms": 15}, {"at": 90, "ms": 9}],
		"gapMs": 220,
	},
	"sent_stop": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.28, "ms": 45}],
		"handheld": [{"at": 0, "ms": 25}],
		"gapMs": 220,
	},
	# A rival's stick strike has started (pitch 3), on the defender's pad: two light taps for a blow from above or toward, one low knock for below or away.
	"incoming_high": {
		"pad": [{"at": 0, "weak": 0.55, "strong": 0.12, "ms": 20}, {"at": 45, "weak": 0.3, "strong": 0.1, "ms": 20}],
		"handheld": [{"at": 0, "ms": 14}, {"at": 45, "ms": 10}],
		"gapMs": 200,
	},
	# A beam is on its way and the receiver may still answer (row 40, Encounter's `beam_window`): one firm pulse, played again and again at a rising scale through the
	# window (a crescendo to arrival, see beam_window). Both motors, no longer than a heavy's snap.
	"incoming_beam": {
		"pad": [{"at": 0, "weak": 0.4, "strong": 0.5, "ms": 40}],
		"handheld": [{"at": 0, "ms": 26}],
		"gapMs": 100,
	},
	# A stick press the game did not answer (the audit's gap 2): two short dull knocks on the low motor, the sound of a press that went nowhere. The presser only.
	"stick_refused": {
		"pad": [{"at": 0, "weak": 0.05, "strong": 0.35, "ms": 30}, {"at": 70, "weak": 0.0, "strong": 0.3, "ms": 30}],
		"handheld": [{"at": 0, "ms": 20}, {"at": 70, "ms": 12}],
		"gapMs": 200,
	},
	"incoming_low": {
		"pad": [{"at": 0, "weak": 0.1, "strong": 0.55, "ms": 30}],
		"handheld": [{"at": 0, "ms": 18}],
		"gapMs": 200,
	},
	# Pile-On's warning for a blow from behind, once it is rare and every one must be felt (docs/design/rulings-2026-12-13.md section 5; docs/controls/haptics.md). Asked only while the director's rear rule is on (data/fight/horde.json play.rear).
	# incoming_low's own knock, twice, at Audio's own two knocks (audio/data/horde_cues.json horde.behind, 0 and 130 ms): the second is still felt when a hit took the motors on the first one's tick. `overrides`: the 80 ms slot gap never drops it.
	# `quiet`: it does not take the pad's clock, so the hit after it is never shut out. Its own gapMs (200, incoming_low's) still holds: two askings that close are one warning, and the motor is never on more than half the time.
	"warn_behind": {
		"pad": [{"at": 0, "weak": 0.1, "strong": 0.55, "ms": 30}, {"at": 130, "weak": 0.1, "strong": 0.55, "ms": 30}],
		"handheld": [{"at": 0, "ms": 18}, {"at": 130, "ms": 18}],
		"gapMs": 200,
		"overrides": true,
		"quiet": true,
	},
	# A thump with a ring after it: the pluck and the head snap, then the ring (Audio's shape, 150 ms in all). The launcher only.
	"launch_open": {
		"pad": [{"at": 0, "weak": 0.3, "strong": 0.7, "ms": 80}, {"at": 90, "weak": 0.2, "strong": 0.0, "ms": 60}],
		"handheld": [{"at": 0, "ms": 25}, {"at": 85, "ms": 10}],
		"gapMs": 300,
	},
	# The form is ready: two light taps, the second firmer. Rising, so it says "now" rather than "hit".
	"form_prompt": {
		"pad": [{"at": 0, "weak": 0.25, "strong": 0.25, "ms": 20}, {"at": 70, "weak": 0.4, "strong": 0.4, "ms": 30}],
		"handheld": [{"at": 0, "ms": 10}, {"at": 70, "ms": 20}],
		"gapMs": 200,
	},
	# The air brake can be set: one sharp tick on the high motor alone. Nothing low in it, which is what tells it from every other kind.
	"brake_ready": {
		"pad": [{"at": 0, "weak": 0.6, "strong": 0.0, "ms": 20}],
		"handheld": [{"at": 0, "ms": 10}],
		"gapMs": 200,
	},
	# The heavy's charge is full: one firm snap on both motors.
	"charge_full": {
		"pad": [{"at": 0, "weak": 0.5, "strong": 0.6, "ms": 40}],
		"handheld": [{"at": 0, "ms": 35}],
		"gapMs": 200,
	},
	# The clinch's pulse (every 20 ticks): a low creak, then a faint scrape after it. Scaled by the grip.
	"clinch_pulse": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.3, "ms": 30}, {"at": 50, "weak": 0.15, "strong": 0.0, "ms": 20}],
		"handheld": [{"at": 0, "ms": 15}, {"at": 50, "ms": 10}],
		"gapMs": 250,
	},
	# The beam struggle, off the beat: a player's own surge (a bright tick, the high motor) and a surge made against him (a heavy low
	# push), both scaled by the share of the point the pusher holds. The loser's end is once.
	"struggle_push": {
		"pad": [{"at": 0, "weak": 0.5, "strong": 0.1, "ms": 25}],
		"handheld": [{"at": 0, "ms": 20}],
		"gapMs": 100,
		"follows": true,
		"quiet": true,
	},
	"struggle_pushed": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.6, "ms": 40}],
		"handheld": [{"at": 0, "ms": 30}],
		"gapMs": 160,
		"follows": true,
	},
	"struggle_lose": {
		"pad": [{"at": 0, "weak": 0.4, "strong": 0.8, "ms": 60}],
		"handheld": [{"at": 0, "ms": 40}],
		"gapMs": 300,
		"overrides": true,
	},
	# The beam-trial struggle (docs/controls/beam-struggle-rumble.md; read only while DirBeamPlay data space.enabled): the pulse is a thud on both pads, a caught surge is the strongest thing in the struggle,
	# and holding the stick toward him is a low hum between the pulses (the one kind longer than 160 ms: it sustains; it starts 120 ms in, after the pulse's thud, and overrides the slot gap it shares with it).
	"struggle_beat": {
		"pad": [{"at": 0, "weak": 0.1, "strong": 0.5, "ms": 45}],
		"handheld": [{"at": 0, "ms": 27}],
		"gapMs": 300,
		"follows": true,
	},
	"struggle_catch": {
		"pad": [{"at": 0, "weak": 0.35, "strong": 0.85, "ms": 55}, {"at": 70, "weak": 0.0, "strong": 0.4, "ms": 30}],
		"handheld": [{"at": 0, "ms": 45}, {"at": 70, "ms": 14}],
		"gapMs": 200,
		"overrides": true,
	},
	"struggle_hold": {
		"pad": [{"at": 120, "weak": 0.0, "strong": 0.2, "ms": 240}],
		"handheld": [{"at": 120, "ms": 240}],
		"gapMs": 480,
		"overrides": true,
	},
	# A charge lost (docs/controls/charge-lost.md; switches.chargeLostCue). Low and chunky, no brighter than a thud (Orb), and none a flash of anything: the charger's pad only.
	# The foe's blow took it: the thud of being hit, cut short, then two dying echoes (a held breath let out). `overrides`: it plays even inside the slot-wide gap of the hit_taken that came with it, and replaces it.
	"charge_broken": {
		"pad": [{"at": 0, "weak": 0.15, "strong": 0.9, "ms": 45}, {"at": 75, "weak": 0.0, "strong": 0.5, "ms": 30}, {"at": 125, "weak": 0.0, "strong": 0.25, "ms": 30}],
		"handheld": [{"at": 0, "ms": 40}, {"at": 75, "ms": 20}, {"at": 125, "ms": 12}],
		"gapMs": 300,
		"overrides": true,
	},
	# Lost with nobody's blow on it, to a stagger or the brawl's end: no punch, a slow sag on the low motor.
	"charge_lapsed": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.4, "ms": 60}, {"at": 80, "weak": 0.0, "strong": 0.2, "ms": 60}],
		"handheld": [{"at": 0, "ms": 30}, {"at": 80, "ms": 25}],
		"gapMs": 300,
		"overrides": true,
	},
	# A charge in place has planted (the grab-and-charges trial, Encounter's charge_plant cue): one light low tick, the charger's pad only, played by the hub when the charge's look starts (PLANT_LOOK_TICKS).
	"charge_plant": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.3, "ms": 35}],
		"handheld": [{"at": 0, "ms": 16}],
		"gapMs": 200,
	},
	# A right-stick hold let go of before its first stage: one faint low tap, the least thing the pad says.
	"hold_short": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.2, "ms": 25}],
		"handheld": [{"at": 0, "ms": 14}],
		"gapMs": 400,
	},
	# A change of target you might not expect (docs/controls/target-tap.md; switches.hapticTarget; the target spec's step 2): one clearly felt pulse on the low motor, under 60 ms, never stronger than a light blow
	# (a landed light blow is blow_land at 0.3: low motor 0.327 for 30 ms; this is 0.2 for 30 ms) and nothing on the high motor. The pad of the player whose target changed. `quiet`: it never takes the pad's clock
	# (plan: a hit, or anything else, plays through it). Its strength and length are `haptics.targetTap.strong` and `.ms` in data (steps), its limits in ticks (SimHaptics.target_tap_requests); no gapMs of its own.
	"target_tap": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.2, "ms": 30}],
		"handheld": [{"at": 0, "ms": 15}],
		"gapMs": 0,
		"quiet": true,
	},
	# Auto-target flipped by both clicks (switches.targetClicks): two quick taps for on, one slow tap for off. Never the only word: UI shows the setting's state.
	"target_auto_on": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.2, "ms": 30}, {"at": 110, "weak": 0.0, "strong": 0.2, "ms": 30}],
		"handheld": [{"at": 0, "ms": 15}, {"at": 110, "ms": 15}],
		"gapMs": 300,
		"quiet": true,
	},
	"target_auto_off": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.2, "ms": 120}],
		"handheld": [{"at": 0, "ms": 60}],
		"gapMs": 300,
		"quiet": true,
	},
	# The player's setting "Target tap" (docs/controls/target-tap.md; options keys target_tap and target_tap_p2): Soft and Strong are the same pulse at the other two strengths, Medium is target_tap above. Soft is 0.15 for 22 ms (the least a pad
	# shows), Strong 0.3 for 30 ms (about a light blow's own strength, the most the data allows). The numbers are `haptics.targetTap.levels.soft` and `.strong` in data (steps).
	"target_tap_soft": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.15, "ms": 22}],
		"handheld": [{"at": 0, "ms": 11}],
		"gapMs": 0,
		"quiet": true,
	},
	"target_tap_strong": {
		"pad": [{"at": 0, "weak": 0.0, "strong": 0.3, "ms": 30}],
		"handheld": [{"at": 0, "ms": 19}],
		"gapMs": 0,
		"quiet": true,
	},
}
## The player's Target tap setting to the kind that plays it ("off" plays nothing).
const TAP_KINDS: Dictionary = {"soft": "target_tap_soft", "medium": "target_tap", "strong": "target_tap_strong"}
const MIN_GAP_MS: int = 80
const PAD_MIN_MS: int = 20
const HANDHELD_MIN_MS: int = 10
const SCALE_MIN: float = 0.35
const PAD_MIN_STRENGTH: float = 0.15
const GRIP_STEPS: int = 5
const SHARP_BOOST: float = 0.25
const TARGET_GAP_TICKS: int = 30
const TARGET_GAP_UNCAUSED_TICKS: int = 15
const TARGET_WINDOW_TICKS: int = 60
const TARGET_MOST_IN_WINDOW: int = 2
## A change the player chose (the D-pad's previous or next target; the cue horde_target, text "step"): every one is answered, so it is rationed far more lightly than the unchosen ones above.
const STEP_GAP_TICKS: int = 8
const STEP_MOST_IN_WINDOW: int = 4
const HORDE_LUNGE_MIN_BH: int = 3
const MAX_STEPS: int = 4
const MAX_AT_MS: int = 1000


## The beam trial's switch (Encounter, brief 2: data/director/interrupts.json beamPlays.space.enabled, read through DirBeamPlay). Off on main: every mapping below stays as it was.
static func beam_trial_on() -> bool:
	return bool(DirBeamPlay.data().get("space", {}).get("enabled", false))


## The grab-and-charges trial (Encounter, brief 1: data/director/interrupts.json grabCharge.enabled). Off on main.
static func grab_charge_on() -> bool:
	return bool(DirInterrupt.data().get("grabCharge", {}).get("enabled", false))


## What the hub needs from the director's cues (it reads no sim events itself). requests() notes it as the host hands it each tick's cues, and the hub takes it with the slot's next intent:
## lunge: a lunge started for the slot; plant: "" or the charge that planted ("b" or "stick", Encounter's charge_plant). View side only: nothing here is read by the sim.
const PLANT_LOOK_TICKS: int = 4   # a planted charge's look starts this many ticks after the plant (Game Design, grab-and-charges.md 2d): the pulse waits with it
static var _heard_lunge: Array = [false, false]
static var _heard_plant: Array = ["", ""]


static func take_heard(slot: int) -> Dictionary:
	var out: Dictionary = {"lunge": bool(_heard_lunge[slot]), "plant": String(_heard_plant[slot])}
	_heard_lunge[slot] = false
	_heard_plant[slot] = ""
	return out


## The beam-answer window (row 40). Encounter's cue `beam_window` (UI's contract): text "start" or "end", actor = the shooter, target = the receiver, `n` = the ticks from
## the hand to the front's arrival, `k` = the beam's level, and an optional `dodge_from`; the host passes `text` and `n` (as `ticks`). "start" opens it, "end" closes it. Returns {} when the switch is off or the cue is
## not a window; else {slot: the receiver, open: bool, pulses: [{at: ms after the cue, scale: 0 to 1}]}: a crescendo of `incoming_beam` pulses, one per 200 ms of the window
## (1 to 5), spaced evenly inside it and rising from 0.3 to 1.0, the last well before arrival. Pure; the host plays them on its timers and drops the rest when the window closes.
static func beam_window(actor: int, target: int, text: String, ticks: float) -> Dictionary:
	if not SimInputData.haptic_beam_on():
		return {}
	var slot: int = target if (target >= 0 and target <= 1 and target != actor) else (1 - actor if (actor >= 0 and actor <= 1) else -1)
	if slot < 0:
		return {}
	if text != "start" or ticks < 1.0:
		return {"slot": slot, "open": false, "pulses": []}
	var length_ms: int = int(ticks * 1000.0 / 60.0)
	var n: int = clampi(int(float(length_ms) / 200.0), 1, 5)
	var pulses: Array = []
	for k in range(1, n + 1):
		pulses.append({"at": int(float(length_ms * k) / float(n + 1)), "scale": 0.3 + 0.7 * float(k) / float(n)})
	return {"slot": slot, "open": true, "pulses": pulses}


## The ladder's pulses (pitch 1): the rungs a held strike's charge has newly reached, from `from_level` to `to_level` (0 to 3). The hub keeps the levels
## it saw and calls this when one rises; nothing here reads the sim.
static func ladder_requests(slot: int, from_level: int, to_level: int) -> Array:
	var out: Array = []
	for rung in range(maxi(from_level, 0) + 1, mini(to_level, 3) + 1):
		out.append({"slot": slot, "kind": "ladder_%d" % rung, "scale": 1.0})
	return out


## The pulse for a charge that has reached stage `n` of `of` (UI's `charge_stage` cue, docs/ui/charge-stages.md; docs/controls/beam-aim-feel.md section 5): the first stage is the
## tick (ladder_1), the last the thud with its ring (ladder_3), those between the knock (ladder_2) rising from 0.7 to 1.0 of its strength, so a six-stage charge climbs without any
## pulse louder than the top. [] for stage 0 or a stage outside 1..of. A two-stage charge is the tick, then the thud. Needs switches.hapticLadder.
static func stage_requests(slot: int, n: int, of: int) -> Array:
	if not SimInputData.haptic_ladder_on() or slot < 0 or slot > 1 or of < 1 or n < 1 or n > of:
		return []
	if n == of:
		return [{"slot": slot, "kind": "ladder_3", "scale": 1.0}]
	if n == 1:
		return [{"slot": slot, "kind": "ladder_1", "scale": 1.0}]
	var rise: float = float(n - 2) / float(maxi(1, of - 3))
	return [{"slot": slot, "kind": "ladder_2", "scale": 0.7 + 0.3 * clampf(rise, 0.0, 1.0)}]


## The thump that answers a throw: the thrower's pad, scaled by the charge reached (level 1 to `of`; 0.4 at the first rung up to 1.0 at the last). A flick (level 0) throws no thump,
## so a mashed quick strike never buzzes. Needs switches.hapticLadder.
static func release_requests(slot: int, level: int, of: int = 3) -> Array:
	if not SimInputData.haptic_ladder_on() or slot < 0 or slot > 1 or level < 1 or of < 1:
		return []
	return [{"slot": slot, "kind": "release_thump", "scale": 0.4 + 0.6 * clampf(float(level) / float(of), 0.0, 1.0)}]


## Every press answered (docs/controls/refusals.md): the reason codes of the presses the game lets go of, which UI can show ("a word at the edge, the first few times") and which ride on the `reason` key of a
## stick_refused request. `word` is a suggested English word for the edge (UI owns the final string), `owner` says whose drop it is, `what` what happened. The pad's knock is the same for all: a press that went nowhere.
const REFUSALS: Dictionary = {
	"face_late": {"word": "Too late", "owner": "controls", "what": "a face press waited behind the stick for longer than strike.queueTicks and went"},
	"face_overflow": {"word": "Too many", "owner": "controls", "what": "a fourth face press behind the stick: the oldest went (strike.queueDepth)"},
	"no_answer": {"word": "No answer", "owner": "controls", "what": "a stick request the director never started inside strike.refuseTicks"},
	"no_energy": {"word": "No energy", "owner": "encounter", "what": "the press would cost more energy than he has (the director's stick_refused text ki)"},
	"hit": {"word": "Hit", "owner": "encounter", "what": "the charge was lost to a hit (text taken)"},
	"too_late": {"word": "Too late", "owner": "encounter", "what": "the request waited too long for the fighter to act (text late)"},
	"replaced": {"word": "Replaced", "owner": "encounter", "what": "a newer press took the buffered one's place (text replaced)"},
	"no_reach": {"word": "Out of reach", "owner": "encounter", "what": "it cannot reach him in the air (text chase)"},
	"answered": {"word": "Answered", "owner": "encounter", "what": "a planned exchange took the request: his rival's answer (text answered)"},
	"dodged": {"word": "Dodged", "owner": "encounter", "what": "the request was dodged out of (text dodged)"},
	"cancelled": {"word": "Cancelled", "owner": "encounter", "what": "the guard or the dodge ended the charge (text cancel)"},
	"not_yours": {"word": "Not yours", "owner": "encounter", "what": "the first move belongs to his rival (text refused)"},
	"busy": {"word": "Busy", "owner": "encounter", "what": "the fighter could not act: a state number as the text (the old shape; the director now says which of the four below)"},
	"launched": {"word": "In the air", "owner": "encounter", "what": "he could not act because he was launched (refusal-reasons: DirExchange.cantWhy)"},
	"down": {"word": "Down", "owner": "encounter", "what": "he could not act because he was down (refusal-reasons)"},
	"stunned": {"word": "Stunned", "owner": "encounter", "what": "he could not act because he was stunned (refusal-reasons)"},
	"locked": {"word": "Locked", "owner": "encounter", "what": "he could not act because an exchange held him (refusal-reasons)"},
	"recovering": {"word": "Recovering", "owner": "encounter", "what": "a flick made early in his flight was too old to be his first blow out (flickKeep.recoverTicks; refusal-reasons)"},
	"set_piece": {"word": "In a move", "owner": "encounter", "what": "a finisher, the KO, a set piece in a brawl or a beam struggle: the flick would be stale (refusal-reasons)"},
	"chord": {"word": "One at a time", "owner": "controls", "what": "two attack buttons on one tick: the bigger went, the smaller was let go of (switches.chordPick)"},
	"charging": {"word": "Charging", "owner": "controls", "what": "a right-stick push while RT is held: the charge owns the stick, the strike stick is inert (strike.inertMasks; switches.inertKnock), or a far X or Y while a charge is on where he stands (press.padAnswers)"},
	"warding": {"word": "Warding", "owner": "controls", "what": "a right-stick push while LB and RB are both held: the strike stick is inert (strike.inertMasks; switches.inertKnock)"},
	"charge_broken": {"word": "Charge broken", "owner": "controls", "what": "a heavy's charge, a stick strike's or a beam hold's was taken by the foe's blow (switches.chargeLostCue)"},
	"charge_lapsed": {"word": "Charge lost", "owner": "controls", "what": "a heavy's charge was lost to a stagger or the brawl's end, with no blow of the foe's on it (switches.chargeLostCue)"},
	"hold_short": {"word": "Hold longer", "owner": "controls", "what": "a right-stick hold was let go of before its first stage, after strike.shortHoldTicks (switches.chargeLostCue)"},
	"queue_full": {"word": "Queue full", "owner": "encounter", "what": "three blows already waiting and the cooldown holds them: one knock a burst (refusal-reasons)"},
	"stun_limit": {"word": "One a string", "owner": "encounter", "what": "a stick stun held back by the one-a-string rule"},
	"queue_expired": {"word": "Too slow", "owner": "encounter", "what": "the director's attack queue ran out before it could start the blow"},
	"block_lockout": {"word": "Block cooling", "owner": "encounter", "what": "the perfect block's anti-mash lockout held the press"},
	"too_close": {"word": "Too close", "owner": "encounter", "what": "a quick RB flick in a brawl: the heavy blast can't go in an exchange he is in (stick_refused source close)"},
	"cooling": {"word": "Cooling", "owner": "encounter", "what": "the stick's beam met the signature's wait (stick_refused source cooling)"},
	"soon": {"word": "Soon", "owner": "encounter", "what": "the beam is waiting for its target to be free to act, up to maxWaitTicks (stick_refused source soon)"},
	"no_target": {"word": "No one else", "owner": "encounter", "what": "a previous or next target press with nobody else to switch to (press_refused, source no_target): the existing refusal knock, and the fighter's turn is the answer to every press that did switch"},
	"horde_sig": {"word": "Not now", "owner": "encounter", "what": "the signature, or the stick's beam, pressed in a horde match: refused in its first size (press_refused, or stick_refused, source horde_sig)"},
	"horde_grab": {"word": "Not now", "owner": "encounter", "what": "the grab pressed in a horde match: refused in its first size (press_refused, source horde_grab)"},
	"steering": {"word": "Steering away", "owner": "encounter", "what": "a right-stick flick while the left stick is held away from the rival, out of reach (press.padAnswers)"},
	"other": {"word": "Not now", "owner": "controls", "what": "a refusal whose text this table does not know"},
}
## The director's stick_refused cue reasons (the cue's `source`; its `text` is the stick's direction), as codes.
const REFUSAL_TEXT: Dictionary = {"ki": "no_energy", "taken": "hit", "late": "too_late", "replaced": "replaced", "chase": "no_reach", "answered": "answered", "dodged": "dodged", "cancel": "cancelled", "refused": "not_yours", "close": "too_close", "cooling": "cooling", "soon": "soon"}


## The seat (0 or 1) a horde cue names by its keys ("p1" or "p2"), or -1.
static func _seat_of_keys(keys: String) -> int:
	return 0 if keys == "p1" else (1 if keys == "p2" else -1)


## The reason code for a refusal cue's reason (its `source`, hud-spec sections 84 and 85): a known code passes through, the director's words map (REFUSAL_TEXT), a number (a state mask) is "busy", anything else "other".
static func refusal_code(text: String) -> String:
	if REFUSALS.has(text):
		return text
	if REFUSAL_TEXT.has(text):
		return String(REFUSAL_TEXT[text])
	if text != "" and text.is_valid_int():
		return "busy"
	return "other"


## The suggested edge word for a code (UI owns the final string); "Not now" for an unknown code.
static func refusal_word(code: String) -> String:
	return String(REFUSALS.get(code, REFUSALS["other"])["word"])


## What the five impact kinds are scaled by.
const BLOW_STRENGTH: Dictionary = {"light": 0.3, "medium": 0.6, "heavy": 1.0, "bolt": 0.3, "blast": 0.7, "guard": 0.2}
const LAND_SPEED_REF: float = 1400.0
const LAUNCH_SPEED_REF: float = 1500.0
const BUILDING_H_REF: float = 300.0
const MEET_SPEED_REF: float = 2500.0   # building_hit (the meet): a body coming in this fast or faster is felt whole
const MEET_KINDS: Dictionary = {"through": ["meet_through", "sent_through", 1.0], "embed": ["meet_embed", "sent_embed", 1.0], "bounce": ["meet_bounce", "sent_bounce", 1.0],
	"stop": ["meet_stop", "sent_stop", 1.0], "glance": ["meet_bounce", "sent_bounce", 0.5]}   # outcome -> the body's kind, the sender's, a weight (a glance is a lighter bounce)


const MEET_LET_GO_TICKS: int = 15   # a quarter second: a body on a building's face can send building_hit tick after tick (a slide); it is felt once, and again only after it has let go this long
static var _meet_last: Dictionary = {}   # "body:building" -> the tick of its last meeting. Presentation only, never read by the sim
static var _meet_newest: int = 0         # the latest tick seen: an earlier one means the ticks started again (a new match)


static func reset_meet_state() -> void:
	_meet_last.clear()
	_meet_newest = 0


## True when this building_hit starts a contact of its body and building, not one going on. Every hit is remembered, so a long slide stays one.
static func _new_meet(e) -> bool:
	var t: int = int(e.tick)
	if t < _meet_newest:
		_meet_last.clear()
	_meet_newest = t
	var key: String = "%d:%d" % [int(e.actor), int(e.b)]
	var since: int = t - int(_meet_last.get(key, t - MEET_LET_GO_TICKS))
	_meet_last[key] = t
	return since >= MEET_LET_GO_TICKS


## The rumble for one sim event, read from the event itself (an SimState.FxEvent; docs/controls/impact-haptics.md). Orb's 2026-10-05 picks that were missing:
##   damage (light, medium, heavy, bolt, blast, guard)  the attacker feels blow_land and the one hit feels hit_taken, scaled by the strength (a guarded blow is dull: 0.2); beams, impacts and
##                                                     hazards (kind beam, impact, anything else) rumble nothing here: the struggle has its own kinds and a landing its own event
##   rush        actor = the fighter closing the gap     -> close_surge (a Pile-On lunge sends no rush: its cue horde_lunge asks for the same surge, in requests)
##   launch      actor = the one sent, target = the launcher (the launcher's own cue is UI's launcher_open)  -> launch_felt on the sent one, scaled by speed
##   land        actor = the one touching down, spd      -> landing_thud, scaled by the speed
##   building_fall  (no fighter)                         -> building_break on both pads, scaled by the height
##   building_hit   actor = the body, owner = its sender, text = through, embed, bounce, stop or glance (only the meet sends a text: with it off, nothing)
##                  -> meet_* on the body's pad and sent_* on the sender's, scaled by the speed it came in at (at least half); a slot over 1 has no pad, an owner of -1 is nobody's.
##                  One shake per body and building until it has let go for MEET_LET_GO_TICKS (_new_meet: the last tick of each contact is remembered)
## [] for any other event, and for all of them with switches.hapticImpact off (the one exception is the cue stick_stage, below, behind its own switch). Reads only the event (stage_event_requests keeps the last stage each pad was told).
static func event_requests(e) -> Array:
	return _seated(_event_requests(e))


static func _event_requests(e) -> Array:
	if String(e.type) == "skid":
		return skid_event_requests(e)
	if String(e.type) == "cue" and String(e.kind) == "stick_stage":
		return stage_event_requests(e)
	if String(e.type) == "cue" and String(e.kind) == "stick_full_send":
		return full_send_requests(e)
	if String(e.type) == "cue" and String(e.kind) == "windup":
		return charge_lost_requests(e)
	if String(e.type) == "cue" and String(e.kind) == "horde_target":
		return target_tap_requests(e)
	if String(e.type) == "cue" and String(e.kind) == "beam_surge" and String(e.text) == "countin":
		# the trial's count-in teaches the timing: a press on the pulse (k 1 or more) is told with a light tick, one off it with nothing; it moves nothing, so nothing is felt on the other pad
		if beam_trial_on() and int(e.k) > 0 and int(e.actor) >= 0 and int(e.actor) <= 1:
			return [{"slot": int(e.actor), "kind": "struggle_push", "scale": 0.4}]
		return []
	if not SimInputData.haptic_impact_on():
		return []
	match String(e.type):
		"damage":
			var strength: float = float(BLOW_STRENGTH.get(String(e.kind), -1.0))
			if strength < 0.0:
				return []
			var out: Array = []
			var a: int = int(e.attacker)
			var v: int = int(e.victim)
			if a >= 0 and a <= 1 and a != v:
				out.append({"slot": a, "kind": "blow_land", "scale": strength})
			if v >= 0 and v <= 1 and a != v:
				out.append({"slot": v, "kind": "hit_taken", "scale": strength})
			return out
		"rush":
			var r: int = int(e.actor)
			return [{"slot": r, "kind": "close_surge", "scale": 1.0}] if r >= 0 and r <= 1 else []
		"launch":
			var s: int = int(e.actor)
			if s < 0 or s > 1:
				return []
			return [{"slot": s, "kind": "launch_felt", "scale": clampf(float(e.amount) / LAUNCH_SPEED_REF, 0.3, 1.0)}]
		"land":
			var l: int = int(e.actor)
			if l < 0 or l > 1:
				return []
			return [{"slot": l, "kind": "landing_thud", "scale": clampf(float(e.spd) / LAND_SPEED_REF, 0.25, 1.0)}]
		"building_hit":
			var mk: Array = MEET_KINDS.get(String(e.text), [])
			if mk.is_empty() or not _new_meet(e):
				return []
			var ms: float = clampf(float(e.spd) / MEET_SPEED_REF, 0.5, 1.0) * float(mk[2])
			var body: int = int(e.actor)
			var sender: int = int(e.owner)
			var felt: Array = []
			if body >= 0 and body <= 1:
				felt.append({"slot": body, "kind": mk[0], "scale": ms})
			if sender >= 0 and sender <= 1 and sender != body:
				felt.append({"slot": sender, "kind": mk[1], "scale": ms})
			return felt
		"building_fall":
			var sc: float = clampf(float(e.depth) / BUILDING_H_REF, 0.3, 1.0)
			return [{"slot": 0, "kind": "building_break", "scale": sc}, {"slot": 1, "kind": "building_break", "scale": sc}]
	return []


## A heavy's wind-up or charge that did not get thrown (the director's `windup` cue, text "end", source "b" for the big blow; k 2 stopped by a blow, 3 lost to a stagger or the brawl's end; 1 thrown and 4 a miss are the
## player's own and say nothing here): the charger's pad gets charge_broken (the foe's blow took it) or charge_lapsed (nobody's). Needs switches.chargeLostCue; reads the cue and nothing else.
static func charge_lost_requests(e) -> Array:
	if not SimInputData.charge_lost_cue_on() or String(e.text) != "end" or String(e.source) != "b":
		return []
	var slot: int = int(e.actor)
	if slot < 0 or slot > 1:
		return []
	match int(e.k):
		2:
			return [{"slot": slot, "kind": "charge_broken", "scale": 1.0, "reason": "charge_broken"}]
		3:
			return [{"slot": slot, "kind": "charge_lapsed", "scale": 1.0, "reason": "charge_lapsed"}]
	return []


## A change of target that could surprise the player (Encounter's cue horde_target: text the cause, source "keys|had|own", actor the player whose target changed; the target spec's step 2, docs/controls/target-tap.md;
## switches.hapticTarget): one `target_tap` on that player's pad, for the causes the spec gives a knock: a point or a press from one enemy to another (had 1), and a fall someone else made (own 0). Quiet for a point or
## a press from nobody (the swing that follows carries it), your own fall (the knock-out's thud just played), a leash, an escape and anything else. The pack bodies (an actor over 1) have no pad.
## The dig's rumble (docs/controls/brake-let-go.md; switches.hapticSkid, off; data haptics.skid). As on the rumble toy (docs/controls/toys/skid-rumble.html): heavy while LT is down on a
## sliding body, from the first touch; light once a let-go would get them up (Simulation's `skid` `open` event). Without the body (skid_frame's last argument) it is only while the dig bites.
## It is not a kind: the host asks skid_frame each frame and it renews a short pulse,
## so nothing is left running after a pause, a lost event or the end of a match, and a blow's thud plays over it. Presentation only: it reads the body and writes nothing, and the sim never reads it.
const SKID_DEFAULT: Dictionary = {"heavy": {"weak": 0.45, "strong": 0.7, "handheldMs": 220}, "light": {"weak": 0.25, "strong": 0.0, "handheldMs": 20}, "ms": 220, "everyMs": 100, "afterPulseMs": 150}
static var _skid_dig: Array = [-1, -1]    # per slot, the send's number (the event's n) the dig is biting on, or -1
static var _skid_open: Array = [-1, -1]   # per slot, the send's number whose let-go would get them up, or -1
static var _skid_on: Array = ["", ""]     # the level last sent to the pad
static var _skid_ms: Array = [0, 0]       # host time it was sent
static var _skid_tick: Array = [-1, -1]   # sim tick it was sent on: a paused sim renews nothing


## THE THREE RUMBLES (docs/controls/skid-practice-room.md): "light" heavy then light (the game's own), "ticks" heavy, two sharp ticks, heavy, "off" no dig rumble (every other pulse of the game stays,
## the failed stand's thud too). The slide practice room tries them; the one the player keeps ("liked") is what their pad gets in ordinary fights. A setting, not match state: reset_skid_state leaves it.
const SKID_STYLES: Array = ["light", "ticks", "off"]
const SKID_NAMES: Dictionary = {"light": "Goes light", "ticks": "Two ticks", "off": "Off"}
const SKID_TICKS: Dictionary = {"weak": 1.0, "strong": 0.6, "ms": 35, "gapMs": 70, "leadMs": 40}
static var _skid_liked: Array = ["", ""]   # per slot, the kept rumble, "" none kept
static var _skid_room: Array = ["", ""]    # per slot, the one being tried in the room, "" outside it
static var _skid_style: Array = ["light", "light"]   # the one playing: taken up only between slides, so a change is heard from the next one
static var _skid_tick_from: Array = [-1, -1]   # host time the two ticks began, -1 when no let-go would work


## The rumble a slot is set to: the room's while it's open, else the kept one, else "light".
static func skid_pick(slot: int) -> String:
	if slot < 0 or slot > 1:
		return "light"
	if _skid_room[slot] != "":
		return _skid_room[slot]
	var kept: String = _skid_liked[SimInputData.pref_slot(slot)]
	return kept if kept != "" else "light"


static func set_skid_room(slot: int, on: bool) -> void:
	if slot < 0 or slot > 1:
		return
	_skid_room[slot] = ""
	if on:
		_skid_room[slot] = skid_pick(slot)


## The room's D-pad left (-1) or right (1).
static func skid_room_step(slot: int, by: int) -> void:
	if slot >= 0 and slot <= 1 and _skid_room[slot] != "":
		_skid_room[slot] = SKID_STYLES[posmod(SKID_STYLES.find(_skid_room[slot]) + by, SKID_STYLES.size())]


## The kept rumble: the room's D-pad up, or the host restoring the player's saved setting. Anything unknown is none.
static func set_skid_liked(slot: int, style: String) -> void:
	if slot >= 0 and slot <= 1:
		_skid_liked[slot] = style if SKID_STYLES.has(style) else ""


static func skid_liked(slot: int) -> String:
	return _skid_liked[slot] if slot >= 0 and slot <= 1 else ""


static func _skid_tick_cfg(key: String) -> float:
	return SimInputData.tf(["haptics", "skid", "ticks", key], float(SKID_TICKS[key]))


## Where the two ticks are, ms after a let-go began to work: "gap" (the motors rest), "tick", or "" (over: heavy again).
static func _skid_tick_part(since: int) -> String:
	var lead: int = int(_skid_tick_cfg("leadMs"))
	var ms: int = int(_skid_tick_cfg("ms"))
	var gap: int = int(_skid_tick_cfg("gapMs"))
	var at: int = since - lead
	if at < 0:
		return "gap1"
	if at < ms:
		return "tick1"
	if at < ms + gap:
		return "gap2"
	if at < 2 * ms + gap:
		return "tick2"
	return "gap3" if at < 2 * ms + gap + lead else ""


static func reset_skid_state() -> void:
	_skid_dig = [-1, -1]
	_skid_open = [-1, -1]
	_skid_on = ["", ""]
	_skid_ms = [0, 0]
	_skid_tick = [-1, -1]
	_skid_tick_from = [-1, -1]


## One `skid` event: keeps the state, and returns what plays once (the failed stand's thud). `open` is told once a skid; `close` takes it back.
static func skid_event_requests(e) -> Array:
	var s: int = int(e.actor)
	if s < 0 or s > 1 or not SimInputData.haptic_skid_on():
		return []
	match String(e.text):
		"dig_on":
			_skid_dig[s] = int(e.n)
		"open", "close":
			if String(e.kind) == "up":   # "takeoff" and "tired" are named for later steps
				_skid_open[s] = int(e.n) if String(e.text) == "open" else -1
		"dig_off", "stop":
			_skid_dig[s] = -1
		"fall":
			_skid_dig[s] = -1
			return [{"slot": s, "kind": "landing_thud", "scale": 1.0}]
	return []


static func _skid_cfg(level: String, key: String) -> float:
	return clampf(SimInputData.tf(["haptics", "skid", level, key], float(SKID_DEFAULT[level][key])), 0.0, 1.0)


## The level for a body this frame: "" (none), "heavy" or "light". Read only.
static func _skid_level(slot: int, f) -> String:
	if not SimSkid.skidding(f) or f.slide <= 0.0 or not f.input.brakeHeld or f.hp <= 0.0:
		return ""
	var k = f.skd
	if k.no or k.stopT > 0 or k.fallT > 0 or k.offT > 0:   # getting up, flat or taking off
		return ""
	return "light" if int(_skid_open[slot]) == int(k.n) else "heavy"


## What the host plays for a slot this frame: a plan as `plan` returns, or {}. `tick` is the sim's, `last_ms` when this slot's last one-off pulse played, `body` the slot's fighter (only read).
static func skid_frame(slot: int, tick: int, target: Dictionary, enabled: bool, now_ms: int, last_ms: int, scale: float = 1.0, body = null) -> Dictionary:
	if slot < 0 or slot > 1 or not SimInputData.haptic_skid_on():
		return {}
	if tick < int(_skid_tick[slot]):   # a new match
		_skid_dig[slot] = -1
		_skid_open[slot] = -1
		_skid_tick[slot] = -1
	var level: String = ""
	if enabled and body != null:
		level = _skid_level(slot, body)
	elif enabled and int(_skid_dig[slot]) >= 0:
		level = "light" if int(_skid_open[slot]) == int(_skid_dig[slot]) else "heavy"
	if _skid_on[slot] == "":
		_skid_style[slot] = skid_pick(slot)
	if _skid_style[slot] == "off":
		level = ""
	if level != "light":
		_skid_tick_from[slot] = -1
	var via: String = str(target.get("kind", "none"))
	if via != "pad" and via != "touch":
		return {}
	var quiet: bool = now_ms - last_ms >= int(SimInputData.ti(["haptics", "skid", "afterPulseMs"], int(SKID_DEFAULT["afterPulseMs"])))
	if level == "":
		var was: String = _skid_on[slot]
		_skid_on[slot] = ""
		if was == "" or not quiet or via != "pad":
			return {}   # nothing to stop, or a one-off pulse has already taken its place
		return {"via": "pad", "id": int(target.get("id", -1)), "steps": [{"at": 0, "weak": 0.0, "strong": 0.0, "seconds": 0.02}]}
	if not quiet:
		return {}
	if _skid_style[slot] == "ticks" and level == "light" and via == "pad":
		# the two ticks: each part is sent once, as it begins; then the heavy level again
		if int(_skid_tick_from[slot]) < 0:
			_skid_tick_from[slot] = now_ms
		var part: String = _skid_tick_part(now_ms - int(_skid_tick_from[slot]))
		if part == "":
			level = "heavy"
		else:
			if part == _skid_on[slot]:
				return {}
			_skid_on[slot] = part
			_skid_ms[slot] = now_ms
			_skid_tick[slot] = tick
			var sharp: bool = part.begins_with("tick")
			var tf: float = scale_factor(scale)
			return {"via": "pad", "id": int(target.get("id", -1)), "steps": [{"at": 0, "weak": _scaled(_skid_tick_cfg("weak"), tf, PAD_MIN_STRENGTH) if sharp else 0.0,
				"strong": _scaled(_skid_tick_cfg("strong"), tf, PAD_MIN_STRENGTH) if sharp else 0.0, "seconds": _skid_tick_cfg("ms") / 1000.0 if sharp else 0.02}]}
	var every: int = SimInputData.ti(["haptics", "skid", "everyMs"], int(SKID_DEFAULT["everyMs"]))
	if level == _skid_on[slot] and (now_ms - int(_skid_ms[slot]) < every or tick == int(_skid_tick[slot])):
		return {}
	_skid_on[slot] = level
	_skid_ms[slot] = now_ms
	_skid_tick[slot] = tick
	var f: float = scale_factor(scale)
	if via == "touch":
		return {"via": "handheld", "steps": [{"at": 0, "ms": SimInputData.ti(["haptics", "skid", level, "handheldMs"], int(SKID_DEFAULT[level]["handheldMs"]))}]}
	var ms: int = SimInputData.ti(["haptics", "skid", "ms"], int(SKID_DEFAULT["ms"]))
	return {"via": "pad", "id": int(target.get("id", -1)), "steps": [{"at": 0, "weak": _scaled(_skid_cfg(level, "weak"), f, PAD_MIN_STRENGTH), "strong": _scaled(_skid_cfg(level, "strong"), f, PAD_MIN_STRENGTH), "seconds": float(ms) / 1000.0}]}


## Rationed in sim ticks, as Audio's knock is (audio/data/horde_cues.json target_limit): at most one in gapTicks (30) for a player; a change nobody caused (a fall) skips that gap but never plays within
## gapUncausedTicks (15) of the last; never more than mostInWindow (2) in any windowTicks (60). Counted only when it plays. A tap not played still had its body cue; this is only ever the back-up.
## The only state is each player's last taps, so a tick that runs backwards (a new match) starts them fresh: presentation only, never read by the sim.
static var _tap_ticks: Array = [[], []]
static var _step_ticks: Array = [[], []]   # the same for the changes the player chose: counted apart, so a run of presses never uses the unchosen changes' budget, nor they the presses'


static func reset_target_state() -> void:
	_tap_ticks = [[], []]
	_step_ticks = [[], []]


## Each player's Target tap setting (UI's options target_tap and target_tap_p2: off, soft, medium, strong; medium until told). The host's option change reaches it through SimInputHub.set_tap_level. A setting, not match state:
## reset_target_state leaves it alone. Presentation only, never read by the sim.
static var _tap_level: Array = ["medium", "medium"]


static func set_tap_level(slot: int, level: String) -> void:
	var lv: String = level if level == "off" or TAP_KINDS.has(level) else "medium"
	for s in range(2):
		if slot < 0 or s == slot:
			_tap_level[s] = lv


static func tap_level(slot: int) -> String:
	return str(_tap_level[SimInputData.pref_slot(slot)]) if slot >= 0 and slot <= 1 else "medium"


static func target_tap_requests(e) -> Array:
	if not SimInputData.haptic_target_on():
		return []
	var slot: int = int(e.actor)
	if slot < 0 or slot > 1:
		return []
	if tap_level(slot) == "off":
		return []   # the player's setting: nothing is sent, nothing is counted
	var f: PackedStringArray = String(e.source).split("|")
	var had: bool = f.size() > 1 and f[1] == "1"
	var own: bool = f.size() > 2 and f[2] == "1"
	var uncaused: bool = false
	var chosen: bool = false
	match String(e.text):
		"step":
			chosen = true   # D-pad previous or next that moved the target: the player asked for it, so no `had` or `own` condition
		"point", "press":
			if not had:
				return []
		"fall":
			if own:
				return []
			uncaused = true
		_:
			return []
	var now: int = int(e.tick)
	var played: Array = _step_ticks[slot] if chosen else _tap_ticks[slot]
	if not played.is_empty() and int(played.back()) > now:
		played = []   # the tick went backwards: a new match
	var window: int = SimInputData.ti(["haptics", "targetTap", "windowTicks"], TARGET_WINDOW_TICKS)
	var keep: Array = []
	for t in played:
		if now - int(t) < window:
			keep.append(int(t))
	var gap: int = SimInputData.ti(["haptics", "targetTap", "chosen", "gapTicks"], STEP_GAP_TICKS) if chosen else SimInputData.ti(["haptics", "targetTap", "gapUncausedTicks" if uncaused else "gapTicks"], TARGET_GAP_UNCAUSED_TICKS if uncaused else TARGET_GAP_TICKS)
	var most: int = SimInputData.ti(["haptics", "targetTap", "chosen", "mostInWindow"], STEP_MOST_IN_WINDOW) if chosen else SimInputData.ti(["haptics", "targetTap", "mostInWindow"], TARGET_MOST_IN_WINDOW)
	var last: int = int(keep.back()) if not keep.is_empty() else -1000000
	if now - last < gap or keep.size() >= most:
		if chosen:
			_step_ticks[slot] = keep
		else:
			_tap_ticks[slot] = keep
		return []
	keep.append(now)
	if chosen:
		_step_ticks[slot] = keep
	else:
		_tap_ticks[slot] = keep
	return [{"slot": slot, "kind": String(TAP_KINDS.get(tap_level(slot), "target_tap")), "scale": 1.0}]


## The stick's full send on the sender's pad (docs/controls/full-send-haptic.md; switches.hapticLadder, with the right stick): Encounter's cue `stick_full_send` (actor the sender, source the family) is one `full_send`,
## the slam at full strength, the grounded bury a little under, a send up or across lighter. Presentation only, read from the cue and nothing else.
const FULL_SEND_SCALE: Dictionary = {"slamDown": 1.0, "bury": 0.9, "skyward": 0.8, "across": 0.8, "acrossBehind": 0.8}


static func full_send_requests(e) -> Array:
	if not SimInputData.haptic_ladder_on():
		return []
	var slot: int = int(e.actor)
	if slot < 0 or slot > 1:
		return []
	return [{"slot": slot, "kind": "full_send", "scale": float(FULL_SEND_SCALE.get(String(e.source), 0.8))}]


## The charge's stages on the pad (docs/controls/stage-pulses.md; switches.hapticStages, off): Encounter's cue `stick_stage` (actor the charger, `k` the stage, `n` the count, source "capped" when
## what he can pay stopped the climb) is one pulse by `stage_requests`: the first stage the tick, the last the thud, those between the knock climbing, so a base fighter's two stages are the tick
## and the thud and a six-stage charge climbs. A step down (k under the last) says nothing; "capped" is the knock of a press that went nowhere (stick_refused, 0.6). A first stage is always a
## new charge. The only state is the last stage each pad was told, so a step down is told from a climb: presentation only, never read by the sim.
static var _stage_last: Array = [0, 0]


static func reset_stage_state() -> void:
	_stage_last = [0, 0]


static func stage_event_requests(e) -> Array:
	if not SimInputData.haptic_stages_on():
		return []
	var slot: int = int(e.actor)
	if slot < 0 or slot > 1:
		return []
	var k: int = int(e.k)
	var of: int = int(e.n)
	var last: int = int(_stage_last[slot])
	_stage_last[slot] = k
	if String(e.source) == "capped":
		return [{"slot": slot, "kind": "stick_refused", "scale": 0.6}]
	if k < 1 or of < 1 or k > of or (k <= last and k != 1):
		return []
	return stage_requests(slot, k, of)


## The kinds this knows.
static func kinds() -> Array:
	return DEFAULTS.keys()


## True for a kind that plays even inside the slot-wide gap (it replaces what was just playing): a lost charge arrives on the tick of the blow that took it, and the blow's own thud (hit_taken, 80 ms gap) must not
## shut it out. Its own gapMs still holds, so it can never buzz twice in a row.
static func overrides_slot_gap(kind: String) -> bool:
	return DEFAULTS.has(kind) and bool(DEFAULTS[kind].get("overrides", false))


## True for a kind that never takes the pad's clock (the target tap): what comes next plays as if it had not played, so a faint tap can never shut a hit's thump out (plan).
static func is_quiet(kind: String) -> bool:
	return DEFAULTS.has(kind) and bool(DEFAULTS[kind].get("quiet", false))


## True for a kind that is never shut out by the slot-wide gap and never cuts what it arrived on top of: asked for inside the gap, it starts when the gap ends (plan delays its steps). The struggle's
## pulses, which arrive within a few ticks of each other: the push against you a tick after the beat, the loser's end a tick after the push. And the close surge, asked for a tick after a blow in a mash.
static func follows_slot_gap(kind: String) -> bool:
	return DEFAULTS.has(kind) and bool(DEFAULTS[kind].get("follows", false))


## Per device (its joypad id, or -1 for a phone), the host time of the last pulse a quiet kind played there: plan reads it to tell the pad's clock was set by a tap. Presentation state only, host time, never read by the sim;
## a clock that runs backwards (a new run of the host) is not a tap's.
static var _quiet_clock: Dictionary = {}


static func reset_quiet_clock() -> void:
	_quiet_clock = {}


static func _clock_key(target: Dictionary) -> String:
	return "%s:%d" % [str(target.get("kind", "none")), int(target.get("id", -1))]


## The minimum gap between two requests for one slot, in milliseconds.
static func min_gap_ms() -> int:
	return SimInputData.ti(["haptics", "minGapMs"], MIN_GAP_MS)


## The least time between two requests of one kind for one slot: the kind's own `gapMs`, never under the slot-wide gap. 0 for an unknown kind.
static func kind_gap_ms(kind: String) -> int:
	if not DEFAULTS.has(kind):
		return 0
	return maxi(min_gap_ms(), SimInputData.ti(["haptics", kind, "gapMs"], int(DEFAULTS[kind].get("gapMs", 0))))


## One kind's steps for a device ("pad" or "handheld"), cleaned: each `at` 0 to 1000 ms, motors clamped to 0 to 1, each length raised to the
## hardware floor, a step with no strength (a pad) or no length left out, at most 4 steps, in order of `at`; then scaled (see SCALE).
## [] for an unknown kind.
static func steps(kind: String, device: String, scale: float = 1.0) -> Array:
	if not DEFAULTS.has(kind) or (device != "pad" and device != "handheld"):
		return []
	var raw = SimInputData.t(["haptics", kind, device], DEFAULTS[kind][device])
	if not (raw is Array):
		raw = DEFAULTS[kind][device]
	if TAP_KINDS.values().has(kind) and device == "pad":
		# the two numbers the player's setting picks (docs/controls/target-tap.md): strength and length, on the low motor only. Medium is haptics.targetTap.strong and .ms; Soft and Strong are .levels.soft and .levels.strong
		var d0: Dictionary = DEFAULTS[kind][device][0]
		var base: Array = ["haptics", "targetTap"] if kind == "target_tap" else ["haptics", "targetTap", "levels", "soft" if kind == "target_tap_soft" else "strong"]
		raw = [{"at": 0, "weak": 0.0, "strong": clampf(SimInputData.tf(base + ["strong"], float(d0["strong"])), 0.0, 1.0), "ms": SimInputData.ti(base + ["ms"], int(d0["ms"]))}]
	var floor_ms: int = SimInputData.ti(["haptics", "padMinMs"], PAD_MIN_MS) if device == "pad" else SimInputData.ti(["haptics", "handheldMinMs"], HANDHELD_MIN_MS)
	var f: float = scale_factor(scale)
	var min_strength: float = clampf(SimInputData.tf(["haptics", "padMinStrength"], PAD_MIN_STRENGTH), 0.0, 1.0)
	var out: Array = []
	for s in raw:
		if not (s is Dictionary):
			continue
		var ms: int = int(s.get("ms", 0))
		if ms <= 0:
			continue
		ms = maxi(ms, floor_ms)
		var st: Dictionary = {"at": clampi(int(s.get("at", 0)), 0, MAX_AT_MS), "ms": ms}
		if device == "pad":
			var weak: float = clampf(float(s.get("weak", 0.0)), 0.0, 1.0)
			var strong: float = clampf(float(s.get("strong", 0.0)), 0.0, 1.0)
			if weak <= 0.0 and strong <= 0.0:
				continue
			st["weak"] = _scaled(weak, f, min_strength)
			st["strong"] = _scaled(strong, f, min_strength)
		elif f < 1.0:
			st["ms"] = maxi(floor_ms, int(round(float(ms) * f)))
		out.append(st)
	out.sort_custom(func(a, b): return int(a["at"]) < int(b["at"]))
	if out.size() > MAX_STEPS:
		out.resize(MAX_STEPS)
	return out


## A motor value scaled by `f`, raised to the least strength a motor can be felt at, but a motor that was off stays off.
static func _scaled(v: float, f: float, min_strength: float) -> float:
	if v <= 0.0 or f >= 1.0:
		return v
	return clampf(maxf(v * f, min_strength), 0.0, 1.0)


## The factor a scale of 0 to 1 gives: scaleMin at 0, 1 at 1, linear between; anything outside is clamped.
static func scale_factor(scale: float) -> float:
	var lo: float = clampf(SimInputData.tf(["haptics", "scaleMin"], SCALE_MIN), 0.0, 1.0)
	return lo + (1.0 - lo) * clampf(scale, 0.0, 1.0)


## Whether a request at `now_ms` may play, `last_ms` being when this slot's last one did (host milliseconds; the host owns the clock).
## `gap_ms` overrides the slot-wide gap (the kind's own: `kind_gap_ms`).
static func allow(last_ms: int, now_ms: int, gap_ms: int = -1) -> bool:
	var gap: int = min_gap_ms() if gap_ms < 0 else gap_ms
	return now_ms - last_ms >= gap or now_ms < last_ms


## What to play for a request, or {} for nothing. `target` is `hub.rumble_target(slot)` ({kind, id}); `enabled` is the player's haptics
## option; `last_ms` and `now_ms` are the host's clock for this slot (its last pulse of any kind), `last_kind_ms` is when this slot last
## felt this kind (a kind's own gap; default none yet), and `scale` is 0 to 1 (see SCALE). Each step is played `at` milliseconds after the
## request (the first now, the rest on host timers):
##   a pad:   {via: "pad", id, steps: [{at, weak, strong, seconds}]}   -> Input.start_joy_vibration(id, weak, strong, seconds)
##   a phone: {via: "handheld", steps: [{at, ms}]}                      -> Input.vibrate_handheld(ms)
## A keyboard, a slot nobody holds, an unknown kind, the option off, nothing left in the steps, a request too soon after the last or too
## soon after the last of its own kind: {}. A kind that follows (follows_slot_gap) is not dropped for the first of those: its steps start when the slot's gap ends.
static func plan(kind: String, target: Dictionary, enabled: bool, last_ms: int, now_ms: int, scale: float = 1.0, last_kind_ms: int = -1000000) -> Dictionary:
	if not enabled or not DEFAULTS.has(kind):
		return {}
	var key: String = _clock_key(target)
	# A hit always wins: when the last pulse on this pad was a quiet tap, every other kind plays as if the slot had been free (its own gap still holds).
	var tapped: bool = not is_quiet(kind) and _quiet_clock.has(key) and int(_quiet_clock[key]) == last_ms
	var follows: bool = follows_slot_gap(kind)
	if not allow(last_ms, now_ms, 0 if (overrides_slot_gap(kind) or follows or tapped) else -1) or not allow(last_kind_ms, now_ms, kind_gap_ms(kind)):
		return {}
	var played: Dictionary = _plan_steps(kind, target, scale)
	if follows and not tapped and not played.is_empty() and not allow(last_ms, now_ms):
		for s in played["steps"]:
			s["at"] = int(s["at"]) + min_gap_ms() - (now_ms - last_ms)
	if not played.is_empty() and is_quiet(kind):
		_quiet_clock[key] = now_ms
	return played


static func _plan_steps(kind: String, target: Dictionary, scale: float) -> Dictionary:
	match str(target.get("kind", "none")):
		"pad":
			var ps: Array = steps(kind, "pad", scale)
			if ps.is_empty():
				return {}
			var out: Array = []
			for s in ps:
				out.append({"at": int(s["at"]), "weak": float(s["weak"]), "strong": float(s["strong"]), "seconds": float(s["ms"]) / 1000.0})
			return {"via": "pad", "id": int(target.get("id", -1)), "steps": out}
		"touch":
			var hs: Array = steps(kind, "handheld", scale)
			if hs.is_empty():
				return {}
			return {"via": "handheld", "steps": hs}
	return {}


## The pusher's share of the beam struggle's point. `point` is the cue's `amount`: 0 at the firer's hands, 1 at the other's, so the
## firer pushes it up and the other down. 0 to 1, 0.5 at an even tug.
static func push_share(point: float, pusher_is_firer: bool) -> float:
	var p: float = clampf(point, 0.0, 1.0)
	return p if pusher_is_firer else 1.0 - p


## Who feels what for one sim cue: an array of {slot, kind, scale}, [] for a cue that rumbles nothing. The cue's own fields, as the sim
## sends them (`name` the cue's kind, or the event's type for transform_ready):
##   launcher_open        actor = the fighter who may launch           -> that slot, launch_open
##   transform_ready      actor                                        -> that slot, form_prompt
##   charge_full          actor = the charger                          -> that slot, charge_full
##   air_brake text "ready"  actor = the sent fighter (sim/core/brake.gd, -> that slot, brake_ready
##                        once a send, the first tick he could brake;
##                        start and end rumble nothing)
##   grapple_pulse        actor, target, amount = the catcher's grip   -> both, clinch_pulse, scaled by |grip| / 5
##   beam_surge           actor (the pusher), target, amount = the    -> the pusher struggle_push, the other struggle_pushed, both
##                        point after it, text "sharp" (a surge in the  scaled by the pusher's share of the point (a sharp one
##                        window's first tick)                          adds sharpBoost)
##   beam_end text "overwhelmed"   actor = the winner, target = the  -> the target, struggle_lose
##                        overwhelmed fighter
## `firer` is the slot that fired the struggle's first beam (the `beam_struggle` cue's actor, whose hands are the point's 0), which the
## host keeps; -1 if unknown (the surge's actor is then taken as the firer). A beam_stray and every other cue rumble nothing.
## Whether a Pile-On cue says a seat's press was taken, so the hub's "no answer" wait ends (render/core/main.gd, the cue
## loop; SimInputHub.note_press_answered). A right-stick press there says no stick_start: a held one starts a charge
## (horde_charge "start", source "stick"), and a blow is thrown, swung at the air or called off (horde_blow "start",
## "air", "off"). Not the blow's later news (land, whiff, half, a release, a spoiled charge): those follow a face button's
## blow too, well after its press, and could end the wait of a stick press that nothing took.
static func horde_answers(name: String, text: String, source: String) -> bool:
	if name == "horde_blow":
		return text == "start" or text == "air" or text == "off"
	return name == "horde_charge" and text == "start" and source == "stick"


static func requests(name: String, actor: int, target: int, text: String, amount: float, firer: int = -1, source: String = "") -> Array:
	return _seated(_cue_requests(name, actor, target, text, amount, firer, source))


## Only a person's seat has a pad: whatever the event names (a pack body is a slot over 1), no request leaves here for anyone else. Both ways in (requests, event_requests) go through it.
static func _seated(out: Array) -> Array:
	return out.filter(func(r): return int(r["slot"]) >= 0 and int(r["slot"]) <= 1)


static func _cue_requests(name: String, actor: int, target: int, text: String, amount: float, firer: int, source: String) -> Array:
	match name:
		"stick_refused":
			# Encounter's cue when it drops a stick request it cannot start (busy, stunned, in a struggle): actor = the presser. The truth, told as soon as the director knows.
			if SimInputData.charge_lost_cue_on() and (source == "hit" or source == "taken") and actor >= 0 and actor <= 1:
				return [{"slot": actor, "kind": "charge_broken", "scale": 1.0, "reason": "charge_broken"}]   # a stick charge or a beam hold the blow of the foe took: the lost charge, which plays over the blow thud
			if not SimInputData.haptic_refused_on() or actor < 0 or actor > 1:
				return []
			if source == "hit" and SimInputData.haptic_impact_on():
				return []   # a blow that stopped the charge is felt as the blow itself (hit_taken, switches.hapticImpact): a second knock on the same tick is the same news twice. The screen word "Hit" stays UI's
			if source == "soon":
				return []   # a held release waiting on its target's gate is not a refusal: the screen word is enough (the EP, 2026-11-07)
			return [{"slot": actor, "kind": "stick_refused", "scale": 1.0, "reason": refusal_code(source if source != "" else text)}]   # the reason is the cue's source (text is the direction); an old caller with the reason in text still reads
		"press_refused":
			# The director's (or the block's) cue for a press that is not a stick request and was let go of: actor = the presser, source = a reason code (stun_limit, queue_expired, block_lockout).
			if not SimInputData.refusal_cues_on() or actor < 0 or actor > 1:
				return []
			return [{"slot": actor, "kind": "stick_refused", "scale": 1.0, "reason": refusal_code(source if source != "" else text)}]
		"horde_lunge":
			# A Pile-On lunge across a gap (sim/director/horde.gd _throwAt): actor = the seat, text = the gap in whole body heights, said once, at the press. The same close a Versus rush says (close_surge,
			# switches.hapticImpact), from haptics.hordeLunge.minBh body heights up: a shorter one is felt by its hit alone, so a mash in a crowd doesn't buzz on every press. A step in never says it, nor does the pack.
			if not SimInputData.haptic_impact_on() or actor < 0 or actor > 1 or not text.is_valid_int():
				return []
			if int(text) < SimInputData.ti(["haptics", "hordeLunge", "minBh"], HORDE_LUNGE_MIN_BH):
				return []
			return [{"slot": actor, "kind": "close_surge", "scale": 1.0}]
		"horde_down":
			# The horde (sim/director/horde.gd, first size): a seat is put down. The seat's pad sags, as a lost charge does: no punch (the blow that did it has had its thud, hit_taken). A pack body (a slot over 1) has no pad.
			if not SimInputData.haptic_impact_on() or actor < 0 or actor > 1:
				return []
			return [{"slot": actor, "kind": "charge_lapsed", "scale": 1.0}]
		"horde_wind":
			# A pack body winds up a blow at a seat (actor = the pack body; text = the seat's keys, "p1" or "p2"; source "behind" when the seat faces away). Only the one the player cannot see is told, on that seat's pad (switches.hapticIncoming); one in front is on the screen.
			# With the director's rear rule on (play.rear), "behind" is the rear third within 4 body heights, rare, and takes the rear warning (warn_behind: never dropped, never shutting out the hit after it). Off, it is any blow past the
			# back, about 25 a minute, and keeps the incoming cue's low thud.
			var seat: int = _seat_of_keys(text)
			if source != "behind" or seat < 0 or not SimInputData.haptic_incoming_on():
				return []
			return [{"slot": seat, "kind": "warn_behind" if DirHorde.rearOn() else "incoming_low", "scale": 1.0}]
		"lunge_light", "lunge_heavy":
			if actor >= 0 and actor <= 1:
				_heard_lunge[actor] = true   # no pulse of its own here (the close's surge is event_requests'): the hub needs to know the press lunged
			return []
		"charge_plant":
			if actor >= 0 and actor <= 1:
				_heard_plant[actor] = "b" if text == "b" else "stick"
			return []   # the hub plays the pulse PLANT_LOOK_TICKS later, and only if the charge is still held
		"stick_start":
			# Encounter's cue when a stick strike's request begins: actor = the striker, text = its direction as the defender faces it. The defender feels it (switches.hapticIncoming).
			if not SimInputData.haptic_incoming_on() or actor < 0 or actor > 1:
				return []
			match text:
				"toward", "up":
					return [{"slot": 1 - actor, "kind": "incoming_high", "scale": 1.0}]
				"away", "down":
					return [{"slot": 1 - actor, "kind": "incoming_low", "scale": 1.0}]
			return []
		"launcher_open":
			return [{"slot": actor, "kind": "launch_open", "scale": 1.0}] if actor >= 0 else []
		"transform_ready":
			return [{"slot": actor, "kind": "form_prompt", "scale": 1.0}] if actor >= 0 else []
		"charge_full":
			return [{"slot": actor, "kind": "charge_full", "scale": 1.0}] if actor >= 0 else []
		"air_brake":
			return [{"slot": actor, "kind": "brake_ready", "scale": 1.0}] if actor >= 0 and text == "ready" else []
		"grapple_pulse":
			var steps_n: float = float(maxi(1, SimInputData.ti(["haptics", "gripSteps"], GRIP_STEPS)))
			var sc: float = clampf(absf(amount) / steps_n, 0.0, 1.0)
			var out: Array = []
			if actor >= 0:
				out.append({"slot": actor, "kind": "clinch_pulse", "scale": sc})
			if target >= 0 and target != actor:
				out.append({"slot": target, "kind": "clinch_pulse", "scale": sc})
			return out
		"beam_pulse":
			# the struggle's beat (trial only): both fighters' pads; a count-in pulse is softer
			if not beam_trial_on():
				return []
			var beats: Array = []
			for sl in [actor, target]:
				if sl >= 0 and sl <= 1 and (beats.is_empty() or int(beats[0]["slot"]) != sl):
					beats.append({"slot": sl, "kind": "struggle_beat", "scale": 0.6 if text == "countin" else 1.0})
			return beats
		"struggle_hold":
			# Encounter's cue at each pulse for whoever's held stick toward the rival moved the line (trial only): the holder's hum; both pads when both hold
			if not beam_trial_on() or actor < 0 or actor > 1:
				return []
			var hums: Array = [{"slot": actor, "kind": "struggle_hold", "scale": 1.0}]
			if text == "both" and target >= 0 and target <= 1 and target != actor:
				hums.append({"slot": target, "kind": "struggle_hold", "scale": 1.0})
			return hums
		"beam_surge":
			if actor < 0:
				return []
			if beam_trial_on() and text == "countin":
				return []   # the count-in moves nothing; whether the press was on the pulse is the cue's k, read by event_requests
			var other: int = target if target >= 0 and target != actor else 1 - actor
			var share: float = push_share(amount, actor == firer or firer < 0)
			if text == "sharp":
				share = minf(1.0, share + SimInputData.tf(["haptics", "sharpBoost"], SHARP_BOOST))
			# the trial: a caught surge is the strongest pulse of the struggle (never under 0.7); the pusher's share still scales it
			var res: Array = [{"slot": actor, "kind": "struggle_catch" if beam_trial_on() else "struggle_push", "scale": maxf(share, 0.7) if beam_trial_on() else share}]
			if other >= 0 and other != actor:
				res.append({"slot": other, "kind": "struggle_pushed", "scale": share})
			return res
		"beam_end":
			# The sim's cue names the winner as the actor and the overwhelmed fighter as the target.
			return [{"slot": target, "kind": "struggle_lose", "scale": 1.0}] if text == "overwhelmed" and target >= 0 else []
	return []
