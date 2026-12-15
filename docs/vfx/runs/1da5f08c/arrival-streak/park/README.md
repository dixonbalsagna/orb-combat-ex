# arrival-streak: an enemy's entrance streak follows the entrance

VFX, 2026-12-14. Render only. Built on c90b2d86, re-cut on 04cfa6272 (2026-12-15; the effects_check call clashed with the landed speed-lines-heading). Apply: `git apply docs/vfx/pending/arrival-streak/apply.patch`.
The stand-in's second VFX item (docs/ep/proposals/fast-but-readable-2026-12-14.md): with Game Design slowing the arrival, a short streak behind an arriving enemy keeps it looking fast.

## What was wrong

The two thin bands behind an arriving pack body (horde.gd, drawn in shots_view.gd) lasted a fixed 16 ticks, the design's entrance at `respawn.speedMul` 3.2, and faded by the clock. Slow the entrance and the body is still coming in when its streak is already gone. At the data's speed the entrance is 13 ticks, so the streak even outlasted it by 3.

## What it does now

- A horde body's streak follows its entrance: it ends when the body's phase leaves 1 (arriving), with a ceiling of 90 ticks. A body with no horde state (a test's) keeps the 16.
- The bands shorten and fade by the body's own speed (against the entrance's cruising speed), not by the clock, so a slower entrance is drawn all the way in and the streak goes the moment the body stops. At the data's speed the picture is the same, apart from the 3 ticks it no longer outlasts.
- Nothing is drawn over the fighter, no flash, no disc: the same two thin bands.

## The lunge's after-image

Not missing: the sim sends an after-image for every tick of a rush, a seat's lunge among them (sim/core/fighter.gd, 0.16 s each), and Rendering draws them, five at most at once (Legal's m12). If the lunge's after-image doesn't read, that is Rendering's size or Legal's cap, not a gap in VFX.

## Checks

See docs/vfx/runs/04cfa627/arrival-streak.txt. In short:

- `effects_check`: 1396 ok, 0 fail, 0 script errors (5 new rows on the real sim: a slower entrance followed 27 ticks against 13). One landed row (carry-fx: "the entrance streak runs on at slot 5") needed its fixture to say the carried body is arriving (phase 1), as the streak now ends with the entrance.
- Control: with the entrance rule off, 2 of the new rows fail.
- Flash readings, both modes, before and after: the same, PASS (general 2.5, red 0, area 2.5, memory 0.5, no dips); the change draws two thin bands for longer and moves nothing else.
