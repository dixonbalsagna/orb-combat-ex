# Horde strikes: a seat's own X, Y and B in a horde match (Animation, 2026-12-06)

Render only, behind the horde switch. Follows `docs/animation/horde-poses.md`, whose finding it closes: in a horde match a seat's press drew nothing, because the sim has no exchange there and the strike drawing is run from the exchange's beats.

## What it does

The sim sends the press when it is thrown (`DirHorde._throw`): the weight `f.hd.w` (1 X, 2 Y, 3 B), the tick the blow lands `f.hd.at`, and `f.hd.t`, the tick a lunge's flight begins (the target is far). It clears `f.hd.at` when the blow lands or is spoiled by a pack blow.

`AnimFighter._horde_strike` keeps **a private record of the blow in the shape of an exchange** (`DirExchange.newEx`, one `strike` beat at the landing tick and, for a lunge, a `rush` beat), never put in the sim, and the solve hands it to the **same strike drawing a brawl uses** (`_exchange_layers`). So the seat's own pieces, wind-up, snap, contact solve onto the pack body and follow-through are the brawl's, and the blow lands on the sim's tick. A string of presses adds beats to the same record; a blow spoiled before it lands is cancelled there.

Five things differ from a brawl's blow, each found by reading the numbers tick by tick:
- **The piece is chosen once per blow.** The lists open pieces by height above the floor (`striker_air`, `both_ground`), and over a slope that height changes during the blow, so a pick made every frame switched the piece at the landing tick (the list grew from 22 to 23).
- **A blow that has latched its contact point keeps it.** The seat stands almost on its mark (about 11 units at a medium's landing), and the mark's sway put the live point behind it, which skipped the contact solve every other tick (the set-back step flipped between 0 and -20).
- **No contact solve onto a pack body that is away.** A light that fells a body parks it straight up at the landing; the blow is drawn as its key sets it.
- **The piece bridges the horde's contact distance.** The sim lands X, Y and B at 58 units (the brawl's contact spacing; Encounter measured it), and a knee or an elbow falls 5 to 10 units short of that. So the pick takes, from the seat's own list for the weight (the generic list until the fighter's own are baked), only a **hand or a foot** piece, chosen by the blow's number and the body's slot so a string varies. With no such piece in the list the brawl's pick stands. In a staged blow every weight reaches its target (the contact gap is 0.0 at 58 units); the pieces that played were a spear hand, a snap round-kick and a rising palm for X.
- **The seat faces its mark from the first beat of the blow.** The sim turns a seat to its mark only at the landing, so the contact frame was solved while the body still faced away; the body and its face hold now turn to the mark as soon as a blow is on its way.

`RenderAnim.horde_strikes`; `--no-horde-strikes` is the before. Nothing changes with the horde switch off (the first line of `_horde_strike`).

## The entrance, a slot's new body and the fallen picture (the EP's three asks from Rendering's horde-draw park, 2026-12-06)

All three are behind `RenderAnim.horde_poses` (`--no-horde-poses` is the before), so with the horde switch off nothing here runs.

- **The entrance.** A new pack body streaks in for the sim's rush (phase 1: 40 bh at 3.2 times flat out, 16 ticks). In the stills the guard slid in; now `data/anim/horde.json` `arrive` plays `move.sprint` (body almost level, arms swept back, legs streaming) over the rush's own ticks, in over 2 and out over 3, at weight 0.9. The rush's end is read from the body (`f.rush.end`, the sim's own clock). In the web look gate the arriving body leans into its flight, head about 30 units forward of the guard and the back foot trailing 30, and settles to the crowd's posture. The key `arrive` is new to the schema: `grant-tools-horde-anim-schema-arrive.patch` (a window, like `reel` and `flinch`).
- **A slot's new body is forgotten.** `SimHorde.fresh` reuses the slot's fighter object and the per-body state here is keyed by that object, so the new body wore the last body's springs, ragdoll, cue and blow state, and its pair lists were the last fighter's. `RenderAnim.horde_fresh(S, f)` drops the body and builds it again on its next ask, with the version counter carried on (a view skips bone writes when it holds the version it last wrote, so the counter must not go back). `RenderAnim.consume` calls it on the cue `horde_arrive` and on `horde_join` with text `fresh`: Rendering has nothing to call. (A new body's first solve is the rig's rest pose for one frame; the entrance starts 40 bh off screen, and a seat's join is not flown.)
- **The fallen picture's pose.** Today a body in the felled phase (sent or launched) wears `down.ko` and a light that is dropped goes away in the same tick (`DirHorde._away`), so the view's last pose for a light is the reel or the wind-up, not the limp pose. So Rendering should not copy the slot's last pose. `RenderAnim.lying_pose(t)` returns the pose a knocked-out body lies in, t seconds after the knock-out: the stagger going limp over `fallen.in_ticks`, then `down.ko` exactly (flat on the back, hips on the floor, arms out, head turned back). Apply it with `AnimBody.apply(p.q, p.hips, p.curl)`. It is a new pose each ask, null with the horde poses off (the view keeps what it had), and **the pose lies by itself: the view must not rotate it onto its side again** (`FighterView.lie`'s pivot turn of a quarter-turn would stand it up). Facing is the view's, as for every pose. It has no landing settle (no data for one yet): a body knocked out in the air can be the pose falling.

## The window 9 gate (2026-12-07): three faults on the real tree

- **The landing moves while a seat lunges** (Encounter's `horde-lunge-pace`: `DirHorde._pace`). The driver took a changed `hd.at` as a new blow, so a Y or a B played two pieces and was not at contact on the tick it landed. A changed tick while the seat is in flight (`hd.t` 0) is now the same blow: its strike beat and rush beat move. A press after a spoiled blow takes a new record (a cancelled one drew nothing more).
- **A launched pack body sat up as it slid.** On the shore the fight now opens on, the ground's skid and tumble holds and the other later layers raised the knocked-out body's head to 53 units of 68 standing. The limp pose is now laid on again after all of them (a felled pack body and a downed seat), and their root offset goes with it. The view also spins a launched body by the sim's `rot`, which keeps rolling as it slides, so a flat pose there went head first into the ground with its legs up (caught in the look gate): on the ground that spin is taken back out of the pose about the view's own turning point, mirrored with the facing; in the air the tumble stays.
- **Two rows read the wrong thing.** The arrival row compared the body at two different moments with the poses on and off (both now read 14 ticks after it lands in the crowd), and the launched row asked for 30 ticks in the fallen phase, which is the sim's flight and the ground's (now 16).

## The checks (`_test_horde_strikes` in `anim_check`)

| Row | What it reads |
| :--- | :--- |
| each weight, near | the contact solve is whole on the tick the sim lands the blow, its clock within half a tick of the sim's; one piece plays for the whole blow and its contact frame is drawn; the limb travels 12 units or more |
| X and B from 300 units | the same, and the lunge's flight is drawn |
| a string of three presses | the record takes up all three and the contact solve is whole on each landing tick |
| a spoiled blow | no contact at its landing tick or after |
| the joint limits | 0 joints past a limit on screen over 900 ticks with a press thrown every 36 ticks |
| off | with `--no-horde-strikes` no piece plays and no contact frame is drawn |
| the entrance (`_test_horde_arrive`) | mid-entrance the head leans 15 units or more beyond the guard's and the back foot trails to -15 or less; after the settle the body is where it is with the poses off; 0 joints past a limit; with `--no-horde-poses` no streak |
| a slot's new body | a refilled slot's body is a new object, with none of the last body's state and the version on; with `--no-horde-poses` the same object and state |
| the lying pose | long after the fall it is `down.ko` exactly (family prone); at the fall it is the stagger; a new pose each ask; null with the poses off |

The pick's rows: every blow's limb is a hand or a foot, with the gap at the contact frame, and the fallback row (a list with no hand or foot piece keeps the brawl's pick). 27 rows in all.

A control with the driver blinded fails 14 of the rows of the whole set, and one with the bridging pick blinded fails the X limb row.

## Not done

- **Only a thrown press is drawn.** The sim's `hd.at` is a thrown press's landing tick; the horde has no held or charged blow to show a wind-up for.
- **The sim's landing tolerance includes the mark's own speed**, so a blow can land while the mark is far past 58 units (a reeling body at 76 units, in a staged blow); the contact solve steps the seat in for it (22 units in the case measured), and the blow is drawn reaching. Centre to centre the gap reads wide (about 70 units); the body's own width (about 24 units a side) is what the limb bridges.
- **A flying X's step-in is not drawn smoothly by the sim.** `_fly` closes the gap and snaps the rest in the last tick: at 90 units the seat moves 25 units in one tick, at 120 units 68, at 160 units 48, at 250 units 26 (at 58 units, about 2). The seat's drawn body follows the sim, so the jump shows at those ranges; it is Simulation's to ease.
