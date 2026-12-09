# w11-target-body: the body cue for the kept target (the target spec's step 2)

Animation, 2026-12-09, for the EP's brief "target spec step 2, the body cue". **Stacks on main a63c5022f plus Encounter's park `docs/director/pending/w11-kept-target/` (both patches); it needs that park: it reads `DirHorde.targetOn`, `DirHorde.hasTarget` and the cue `horde_target`, which exist only there.** Render only: golden and hashes unchanged, and with the kept-target switch off (`target.enabled` false, as on main) none of it runs.

## What it does, in plain words (the account is `docs/animation/target-body.md`)

In Pile-On with the kept target on:
1. **Your fighter looks at its target.** The face turns to the target's side; the head and chest turn up or down to it. 6 ticks, eased, from wherever the head is. A change made in the middle of a turn starts its own turn, nothing is rate-limited, and two changes in one tick make one turn to the last. A small chin nod (0.12 rad, down and back over the same 6 ticks) is on every change, so a change between two bodies at one height on one side still shows.
2. **The new target squares up.** One short pose (`hz.hold.square`), 12 ticks, at most once per body in 60 ticks. It starts only on a body that is arriving or in the crowd, never over a wind-up, a blow, a reel or a fall; a wind-up that starts inside it cuts it within 3 ticks. The body faces you while you target it.
3. **Nobody targeted: the ready stance** (`hz.hold.ready`). **The drawn face is the sim's own** (`f.face`), not a kept one: the sim turns a free fighter to its mark, and Encounter moves the mark on the player's press (a swing at the air, a refused shot), so that turn is drawn (the stand-in's B1). After a felling blow whose target is let go, the blow's follow-through finishes first, then the ready stance. No swing at the air is drawn (the dropped kept press, the rulings of 2026-12-09).
4. **The arms follow the gaze** (the stand-in's idea, taken): both upper arms take half of the head's pitch (`arm` 0.5), so the guard's hands rise or fall to the target's height. At game size the head turn is about a pixel; the arms are not. Left alone while a blow is drawn.

## The parts

| File | Owner | What |
| :--- | :--- | :--- |
| `w11-target-body.patch` | Animation | `render/anim/anim_fighter.gd` (`_target_layer`, `_seat_target`, `_square_layer`, `_target_face`, `_target_gaze`, three hooks), `render/anim/render_anim.gd` (switch `--no-target-body`, the `horde_target` cue read), the wave file `horde1.mjs` and `data/anim/waves/horde1.poses.json` (two holds), `data/anim/horde.json` (a `target` block), `anim_check.gd` (`_test_target_body`, `_tg_after_blow`; the horde poses row now leaves the two holds out of its 17), `docs/animation/target-body.md` |
| `w11-target-body-tools-grant.patch` | Tools (a grant) | `tools/schemas/anim-horde.schema.json`: the optional `target` block. It must land with the data: the schema is closed and CI's data job fails on an unknown key without it |

Apply in this order, each with `git -c core.autocrlf=false apply`: the kept-target park's two patches, then these two. 0 CR bytes in both.

## The gate (a scratch tree: main a63c5022f + both of Encounter's patches + both of these; one Godot at a time, fresh data a run, below normal)

| Run | Result |
| :--- | :--- |
| `anim_check` | 11,881 checks, passed (the new rows: `_test_target_body`, 27) |
| `joint_scan --strict`, `held_scan --strict`, `lead_scan --strict` | all exit 0 |
| Determinism (`-- --intro --seeds=2 --ticks=900`) | exit 0, every checkpoint the same as the sim alone |
| Golden, regenerated | ad8cf006, byte-equal to main's and to Encounter's park |
| `validate.js` | 351 files, 0 errors, the 2 warnings main has |
| Content screen; a grep of the new files for the machine path and the user name | 0 hits |
| Flash clips (a web build of the scratch tree; the Pile-On scene with the kept target on, 120 ticks from tick 140) | normal: PASS (0 general, 0 red); reduced: PASS (0, 0) |

## The check rows (`_test_target_body`; a horde match with the switch on and a scripted run of target changes made through the director's own `_setTarget`, played with the cue on and off; the sim is the same in both, and a row says so by the gameplay hash)

| Acceptance | Row |
| :--- | :--- |
| (1) turn within about 6 ticks, eased, never limited | the longest isolated change turns the gaze 0.6 rad, done 6 ticks after the frame that draws it (under 2 percent of the turn left), in 6 steps, none over 45 percent of the turn, no head-bone step over half; four changes in seven ticks are four turns and the last is done 6 ticks on; two in one tick make one turn, to the last; a change to a body at the same pitch still moves the head by the nod (0.03 rad wanted) |
| (2) the new target squares up | 8 square-ups in the run, longest 12 ticks, none begins outside phases 1 and 2, gaps of 60 ticks or more, the pose moves the body (24 units at the most off the control), every wind-up is the same sequence from the same start as without the cue, a body winding up, striking or reeling is drawn as without it from the 8th tick of its phase, a wind-up cuts a square-up within 3 ticks |
| (3) nobody: ready stance, the sim's face | head level, ready weight 1.00 against 0.6 wanted, 70 ticks with the drawn face the sim's and turning no oftener than it, **B1: nobody targeted and one enemy 10 bh behind, a swing at the air and a refused shot each turn the drawn face to it (was away, now toward, the sim agrees)**, the hand moves with the ready stance; the dropped-press staging: the ready weight stays under 0.05 through the felling blow's follow-through (38 ticks), comes in after it, and no second blow is drawn |
| (4) render only | gameplay hash the same with the cue on and off; with the switch off every fighter is drawn exactly as without the layer (worst 0.0000 units, hash equal) |
| (5) joints | 0 joints past a limit over 520 ticks for the seat and three pack bodies; both holds within the joint limits; `joint_scan --strict` exit 0 |

## The look gate

Stills with fighters are git-ignored: `docs/animation/private-img/target-body/` (from a scratch Pile-On scene in the web build, same seed, before and after; the scene lives only in the scratch tree's `flash_capture.gd`, not in the park). Crops, top row before, bottom row after: `left-crop.png` (the teal seat faces its target, fists up; it faced the other way before), `right-crop.png` and `square-pair.png` (the red seat in the ready stance facing front where it showed its back before), **`square-body.png` (the square-up: the body is arriving, and in the last frames its arms come up forward in the guard where before they folded; it is subtle at this size and over the arrival's sprint pose, and I would rather say so than call it clear)**. Flash clips of the Pile-On scene, 160 ticks from tick 140, on the build that has the final code: normal PASS (0.5 general, 0 red; the before clip reads the same 0.5, so the scene's own), reduced PASS (0, 0).

## Decisions I made (not in the brief)

- **The face rule.** A square-up turns the body to face the seat if it faced away, and the body keeps its face on that seat while the seat targets it (through its own wind-up when that seat is the one it fights). The alternative, a pose with no turn, made a body with its back to you "square up" to nothing. One place to drop it: `_target_face`.
- **The nod.** Added so that a change between two bodies at the same height on the same side is never invisible. Depth is off in the game today, so on the street plane the head and chest turn reads on the target's side and height only.
- **A seat with nobody is drawn as the sim has it** (B1, above).
- **Flying hard, it does not fly backwards (B2b).** The target's face yields to the usual travel face above 250 units a second, as with the switch off; it comes back when the fighter slows. Meant: a fighter fleeing at speed shows its back, as it does today. Say if Orb wants the eyes kept on the target even then (drop the `absf(f.vx) > TRAVEL_FACE` test in `_target_face`).
- **Two players (B2c).** A pack body keeps its face on the seat that last took it, while that seat targets it and the body is fighting that seat (its own mark). A body fighting the other seat faces the squaring seat for the 12 ticks of the square-up and then goes back to its usual face: with the seats on opposite sides it turns toward the one that took it and back to the one it fights, two turns in about a quarter of a second, at most once in 60 ticks per body. Cut by dropping the face rule for that case if it reads busy.

## NEEDS FROM EP

- **A grant for `tools/schemas/anim-horde.schema.json`** (the second patch, sha1 adf8f745; the first is f3ba309c), which must land with the data.
- **Landing order:** after Encounter's `w11-kept-target`.
- **Orb to judge by eye,** switch on: the nod's size, the ready stance, whether the turn of a squaring body is too busy (first values in `data/anim/horde.json` `target`).

## Risks

- The two holds and the nod are judged on stills of seats only.
- The square-up is barely visible at game size (see the look gate); the depth yaw has not been seen by eye; depth is off in the game.
- `anim_check` time grows by about 20 s (the eight scripted runs of 520 ticks).
