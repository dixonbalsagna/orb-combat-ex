# The beam trial's look (VFX, 2026-11-28)

Draws Encounter's beam-in-space trial (`beamPlays.space.enabled`, off on main). Orb has never won a struggle and must see who is winning and why. All of it is energy in the world: no bar, number or marker, and nothing is drawn over a fighter. Everything here shows only when the sim's switch raises its cues and marks its beams `clashing`; with the switch off the picture is today's.

## What is seen
| Thing | What it says | How |
|---|---|---|
| **The knot** at the meeting point | Who is winning | It stands where the sim's point is. The winner's colour holds more of it and it leans (a point) toward the loser. A dark keyline holds it against any sky |
| **Beads** running down each beam | The beat | One leaves each hand as the last arrives, at one speed, and reaches the knot **on** the pulse (every 30 ticks). The count-in's two are hollow |
| **Strokes** running into the knot | Who is pushing | Along a side's beam only while that fighter holds the stick toward the rival. A player's stick is read at once; the computer's from its cue |
| **The knock** | Your press landed | The knot swells for an instant on a flick on the pulse, a little on an arrival or a count-in press on time. A count-in press off the pulse pinches your own beam instead |
| **Slivers** off a body in a beam | You are being hurt, now | Torn off the far side every tick and carried down the beam, more for more damage; a guard splits them above and below |

Everything is read by place, shape and motion. Nothing changes brightness to say anything: the stand-in's safety note, and the old beat swells' small lift in alpha is not used in this struggle. A bead passes a point twice a second and a stroke at most 1.9 times.

## Under Reduce flashing (the default)
The same four reads. The knot churns at 0.45 of the speed, and a body sheds 4 slivers a tick instead of 5.

## Numbers
`data/vfx/clash.json` `trial` (schema `tools/schemas/vfx-clash.schema.json`).

## Files
`render/vfx/struggle_trial.gd` (the model, in the hub), `struggle_trial_view.gd` and `shaders/struggle_trial.gdshader` (one batch, under `VfxClashView`, so each pane has it and the boot warm-up finds it). The old beat and surge swells are off in this struggle (`beam_struggle.gd` `trial`). The two sim beams that met are not drawn as themselves: no scar or play head (VFX), and Rendering's tube is skipped by the grant patch.

## Known limits
- **The split screen hides the knot.** When the camera splits during a struggle, the meeting point can sit on the divider, off both panes, for a second or more. The struggle needs one view (Camera).
- A body inside a beam also reads white for the whole hold, because each tick of damage is a hit to Rendering's body flash.
- The computer's push is only known at each pulse (`struggle_hold`), and not at all when both hold with equal power.
- The old tug widget and the practice prompt are UI's; sounds are Audio's; rumble is Controls'.

## Under Reduce flashing: quiet through the count-in (RL-529)

For the first second after the beams meet (the two count-in pulses, `trial.quiet_ticks`) the beads and pushing strokes are one pale, see-through tint of the fighter's colour (`quiet_a`, `quiet_lift`): no dark keyline, no pale core, no black centre. Same shapes, places and motion, and the count-in bead stays hollow. They come back to their full drawing over `quiet_ramp` ticks. In one struggle that second read over the flash limit, and the points that changed were mostly these marks' rims running along the two beams. The knot is not changed. With Reduce flashing off nothing changes.
