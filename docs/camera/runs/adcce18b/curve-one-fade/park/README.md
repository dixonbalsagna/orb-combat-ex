# curve-one-fade: one player's globe sum comes in with his height (Camera, 2026-12-16)

This is the flash fix for `pileon-town-night-1p`. Tools' bisect (`docs/tools/runs/9762c4f6/pileon-town-bisect/`) found the clip over its gate since curve-one (498d41eb7): it read 3 at 1024x768 full scale against our gate of 2.5, while the parent read 2. **With this park the clip reads 2 at its worst, in both modes and at both sizes, and passes.** Curve-one's purpose, placing one player where he's drawn high up, is kept. Files: `curve-one-fade.patch` (camera_params.gd, split_rig.gd, tests/pile_calm_check.gd) and `results.txt`.

## What was wrong

Curve-one has the one-player calm picture place bodies with the true globe's sum instead of the flat one. High up the two sums differ a lot: at 150 body heights the flat sum missed the player by up to 19% of the width. Near the ground they differ by a few hundredths. A probe of the clip's own fight (its pad and setup, two cameras on one match, curve-one on and off) found:
- no jump: the globe sum is on from the first tick and never flips;
- the per-tick steps of the two pictures within a fraction of a pixel around the clip's worst second (tick 66).

So curve-one made no fault of its own. It moved the low-down picture slightly, and over pale houses at night that was enough to turn a 2 into a 3.

## What changes

One player's globe sum now comes in with his height:
- the flat sum, exactly as before curve-one, up to 10 body heights over the ground (`CamParams.POC_CURVE_ONE_FROM`);
- the full globe from 30 (`POC_CURVE_ONE_FULL`);
- a smooth blend between: the sum on a radius R / k, with k from 0 to 1, since a bigger radius is a flatter world.

Two players keep the full globe as before. In the clip the player stays under 10 body heights until tick 828, so the whole fight is the parent's picture again.

## Checks

- **The clip, read on an Orb's-state web export of HEAD a9b9c8b84 plus this patch**, through the project's runner (reduced) and capture tools (normal):

| Mode | 960x540 | 1024x768 | Verdict |
| :--- | :--- | :--- | :--- |
| Reduced (the clip as defined) | 1.5 (full), 1.5 (half) | 2 (full), 2 (half) | PASS |
| Normal | 2 (full), 1.5 (half) | 2 (full), 2 (half) | PASS |

  Each capture waited for a minute with the machine under 50% load. The loads at the start and end are in results.txt.
- **pile_calm_check:** 66 of 66 in both states. That is the 65 rows before plus a new row, "one, low down": under 10 body heights one player's picture is the flat sum's to the digit with curve-one on or off, over 3,600 ticks of two matches, one of them the clip's place; at 20 body heights the globe's sum comes in part way. The "one, high up" rows still pass: the sum misses where he's drawn by 0.0 px at 50, 100 and 150 body heights.
- **target_frame_check:** 36 of 36 in both states.
- **Applies** to HEAD alone, before lead-room and the height tilt, or after them.

What Orb would see: nothing new. A one-player fight near the ground is framed exactly as before curve-one, and high up the player still stays in his box.
