# Ground test: which ground change moved the transform clip (2026-12-10)

Sprint A2 job 3, on the EP's word after docs/tools/runs/8a36c864. The clip is `transform-reduced` (Reduce flashing on). On 86d0af0cb it read 3.5/3.5/3.5; on 5bbc5529c and 8a36c8644 it reads 4/4/3 with the same fight and the same camera tick by tick, so the picture changed. The earlier record named two likely causes from window 11: the fair rebake and the calm rebuild. This tests them one at a time. No shipped code changed.

## Result

**The fair rebake is the cause for this clip. The calm rebuild is not.**

| Build (8a36c8644 and) | Primary / 15% lower / 2 s memory | Over the line (ticks) |
| :--- | :--- | :--- |
| nothing reverted (control) | FAIL 4 / 4 / 3 | 256-343 (primary 4, 15% 4); 1240-1297 (15% 3.5) |
| calm rebuild reverted (56691cac8) | FAIL 4 / 4 / 3 | the same two stretches, the same numbers |
| fair rebake reverted (4f1e119bb) | FAIL 3.5 / 3.5 / 3.5 | 256-307 (primary 3); 1240-1297 (primary 3.5, 15% 3.5, 2 s 3.5) |
| 86d0af0cb, as read before (for comparison) | FAIL 3.5 / 3.5 / 3.5 | 256-307 (primary 3); 1240-1297 (primary 3.5, 15% 3.5, 2 s 3.5) |

- With the fair rebake taken out, transform reads exactly what 86d0af0cb read, with the same two stretches at the same ticks and the same numbers in the second one.
- With the calm rebuild taken out, nothing moves. It is also the same as the control in every number and tick, and the control matches the 5bbc5529c reading, so the reading repeats from run to run.
- Red flashes: none in any run. All four still fail the pass line (RL-318); in this clip the fair rebake adds half a flash to the primary and to the 15% count (and the 2 s count reads half a flash lower), so it is not what makes the clip fail.

## What this does and does not say

- It is **one clip**. It says the fair rebake moved transform's reading. It does not say it moved the other clips, and 39 of the 42 clips are different fights from tick 0 anyway (window 10), so no other clip can be tested this way without a fight-matched comparison.
- The test removes the whole commit 4f1e119bb (the fair order and the part-by-part rebakes together, which also puts the older held feet-first patch back). It does not say which of those two parts does it.
- Why, my reading and not tested: with the fair rebake a fresh crater, scorch or groove near the fight shows within a frame or two; before it, the same mark showed up to about 130 frames late (docs/rendering/runs/w11-landing/w10-fair-rebake-README.md), so a change in the ground's brightness now lands in the stretch the flash count looks at. That is a likely explanation, not a result.
- The calm rebuild only acts when a ground material is made again mid-session, so a capture that starts a fresh page would not meet it. That fits the result, but I did not check it.
- The contrast knobs (all off) were not tested here.

## Method

- A scratch clone of main at 8a36c8644 with two scratch commits, each a plain `git revert` of one commit (both applied cleanly): e1d27cef4 (the rebake reverted) and 850f6aa16 (the calm rebuild reverted). They exist only in the scratch clone and are not on main. To redo: `git revert 4f1e119bb` or `git revert 56691cac8` on 8a36c8644.
- Each variant exported to the web the same way as the clip reads (clean tree, import, build info, release export, each in its own folder); the engine file is identical to 8a36c8644's. The data file is 8784 bytes smaller with the rebake reverted and 784 bytes smaller with the calm rebuild reverted, as expected for the code removed.
- Same page words as the reads (`flashcap=1&planet=7&meteor=loud&tiles=1`) and `tools/flash/run-pixels.mjs`, four readings, one lane, one clip at a time, below normal priority, a 40-minute time limit each. Each run took about 9.7 minutes (576 to 580 s). 00:36 to 01:05 Pacific, 2026-12-10.
- Stills of the over-limit stretches show characters and stay outside the repository.
- Numbers per run: `readings.json` beside this file.
