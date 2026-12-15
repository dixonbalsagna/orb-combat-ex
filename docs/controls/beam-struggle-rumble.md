# The beam struggle's rumble (the beam trial, Encounter's brief 2)

Owner: Controls. Park: `docs/controls/pending/beam-struggle-rumble/`. Switch: the trial's own, `data/director/interrupts.json` `beamPlays.space.enabled` (read as `SimHaptics.beam_trial_on()` through `DirBeamPlay.data()`), **off on main: every pulse maps as before.** No new switch, no data row of mine.

## What the pad does while the trial is on

| What the sim says (Encounter's cues) | Whose pad | Pulse | Shape |
|---|---|---|---|
| `beam_pulse` (the struggle's beat, 30 ticks apart); text `countin` on the first two | both fighters | `struggle_beat` (0.6 of it on a count-in) | one thud: strong 0.5, 45 ms |
| `beam_surge` (a caught surge, text `""` or `sharp`) | the pusher: `struggle_catch`; the other: `struggle_pushed` as today | `struggle_catch`, never under 0.7 of its strength | strong 0.85 for 55 ms, then a short tail: the strongest thing in the struggle |
| `struggle_hold` (the held stick that moved the line; text `both` when both hold) | the holder; both when `both` | `struggle_hold` | a low hum, strong 0.2, from 120 ms to 360 ms after the beat; the one pulse longer than 160 ms, and it ends before the next beat (500 ms) |
| `beam_surge` text `countin` (the count-in teaches; it moves nothing) | the presser only | the old light push at 0.4 if the press was on the pulse (the cue's `k` > 0), nothing if it was off | |
| `beam_end` `overwhelmed` | the loser | `struggle_lose`, unchanged | |

**The slot-wide gap (80 ms).** The beat, the hum, both pushes and the end all arrive within a few ticks of each other, so none of the struggle's pulses is dropped for it (each kind's own gap still holds):

- `struggle_catch`, `struggle_hold` and `struggle_lose` **override** it: they play at once. The hum starts 120 ms in, after the beat's thud. The loser's end replaces whatever was playing, and the launch on the same tick adds no second knock.
- `struggle_beat`, `struggle_pushed` and `struggle_push` **follow** it: asked for inside the gap, they start when the gap ends (at most 80 ms late). So a push against you a tick after the beat is felt as thud, then push, and a beat a few ticks after a push still comes.
- `struggle_push` is also **quiet**: a count-in press just before the pulse never shuts the beat out.

Until 2026-12-13 only the catch and the hum overrode the gap: in traced struggles the loser's end never played and most pushes against a fighter were dropped (with the trial off too).

**One limit left.** A surge of your own 5 to 7 ticks after the pulse, while you hold, is cut short when the hum starts.

## What it assumes

- The trial's pulses are 30 ticks (500 ms) apart. If Game Design moves the pulse closer than 360 ms, the hum's end overlaps the next beat (harmless: the beat replaces it) and its 480 ms gap drops every other hum.
- `struggle_hold` is sent once a pulse for whoever's hold moved the line, so "holding" is felt once a beat, not continuously; a continuous hum would need a per-tick cue.
- A pad holding the stick but winning nothing (both hold, the other stronger) gets no cue and no hum: Encounter's cue says who moved the line. When both hold, both hum (text `both`).

## The grab-and-charges trial's pad (folded into this park, 2026-11-28)

The same park carries the pad half of Game Design's `grab-and-charges.md` §2d. Switch: that trial's own, `data/director/interrupts.json` `grabCharge.enabled` (`SimHaptics.grab_charge_on()`), off on main.

| What happens | Pad |
|---|---|
| A charge in place plants (Encounter's `charge_plant`: `b` at 10 ticks, `stick` at 12) | One light low tick (`charge_plant`: strong 0.3, 35 ms) on the charger's pad, **4 ticks after the plant**, with the charge's look |
| The button is let go, or a guard or dodge drops the charge, inside those 4 ticks | Nothing: a slow tap never buzzes a charge that vanishes |
| A stick press from the middle band let go before it planted (a flick that lunges and hits) | No "Hold longer": neither the buzz nor UI's word |
| A stick charge that planted | Nothing new: the stick reaches stage 1 on the tick it plants, so "Hold longer" never follows a plant |
| A stick press with no lunge (in reach, or far) | "Hold longer", as before |

**How it works.** The hub reads no sim events. `SimHaptics.requests`, which the host already calls for every cue, notes a lunge cue and a plant for the actor's slot, and the hub takes the note with that slot's next intent. The hub holds the pulse for the 4 ticks and drops it if the button is no longer held. No host change and no new data.

**The assumption.** The lunge's cue (`lunge_light`, or `lunge_heavy` with the stick's light lunge off) comes out at the press, before the release; the test checks it against the live director on main. If a press waits (the fighter is still recovering) and its lunge starts only after the release, "Hold longer" still plays for it.

## Tested, and not

`sim/input/test/beam_trial_rumble_test.gd` (switch off is the old mapping; every row above; the gap rules). `haptics_test` knows the three kinds and the one that sustains. **Not tried on a pad by hand; the feel is unproven** until Orb plays the trial.

The grab-and-charges half: `sim/input/test/grab_charge_rumble_test.gd` (every row above through a pad on the hub, plus real 8 and 10 tick stick presses at 6 bh on the live director, switch off and on). The plant rows hand `charge_plant` in by hand. Checked against Encounter's re-cut with real holds on the live director: `runs/bb14dc26/rumble-vs-grab-charge.txt`.
