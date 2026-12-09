# A2 job 3, the camera half: what moves the picture in the locked Reduce-mode clips, and what to change

Camera, 2026-12-09, on the EP's brief. Basis: Tools' read of the 42 clips on 86d0af0cb (`docs/tools/runs/86d0af0c/`), and my own headless trace of the camera in 41 of them, run on b2f45a591 (the same shipped code). The trace plays each clip's staging as `tools/flash/flash_worst.gd` does: the real scene, Reduce flashing on, every tick logged. Records: `docs/camera/runs/b2f45a59/job3-motion/`. (`clash-night` is `clash`'s variant, with the same stretches, and was not traced.)

**Window 10 has since moved the fights.** Its hovering start changes where the computer matches begin, so the over-line ticks below belong to the fights on 86d0af0cb. As Tools says, the counts follow the seeds. What carries over is the kind of camera move, which comes back whenever the same kind of fight does.

## The finding

In the over-line stretches the camera moves 3 to 10 times more than in the rest of the same clip. Its displayed travel, meaning the step at its zoom plus half the zoom's change, averages 0.02 to 0.09 of the width a tick inside the stretches, against 0.003 to 0.006 outside them. Across the 15 passing clips, the median second moves 0.14 of the width. The worst second of a stretch moves 0.8 to 4.5 widths, except in the quiet ones.

Four kinds, by what the camera is doing (stretches, not clips):

| Kind | Stretches | What the camera does |
| :--- | ---: | :--- |
| **L, the launch shot** | 10 | The launch's own shot chases a launched body at his speed, over rock and ridges |
| **P, a pane chasing a launched body** | 8 | No shot: a split pane, or the one view, follows him |
| **F, fast free flight** | 16 | Mostly split panes, each chasing one fighter of a pair flying apart or rushing. Mostly rushes. |
| **Q, a quiet camera** | 6 | Little camera motion (under 0.017 a tick). The count is the scenery's contrast, an effect, or a cut-in panel. |

## Why the camera alone cannot finish this

A pixel flashes each time an edge of the scenery crosses it. With the camera chasing a fighter, edges cross a pixel at the camera's speed in the world divided by the spacing of the scenery's bands in the world. That rate doesn't depend on the zoom: zoom in and the bands and the motion grow together. So a camera that keeps chasing at the fighter's speed over banded rock counts about the same at any zoom. The camera has three levers:
- **chase slower**: hold, cap or lag, which shows less of the chase;
- **show less ground**: frame to the sky, or one pane instead of two;
- **change direction less**: for the 2 s memory reading.

The first is Orb's taste. The second is weak: my sky-side and level-follow trials of 2026-12-03 moved single windows by half a point either way. The contrast of the ground (Rendering) acts on every kind at once, including Q, which no camera change touches.

## Clip by clip (86d0af0cb's stretches)

Travel is the mean a tick / worst second, in widths. Changes are ranked in the next section.

| Clip | Stretch | Kind | Travel | Smallest camera change that lowers it |
| :--- | :--- | :--- | :--- | :--- |
| clash | 627-681, 792-846 | F (rush, split 64% / 33%) | 0.021 / 1.14; 0.017 / 0.92 | 2, later split line (not measured yet) |
| rushcity | 186-236, 420-502, 1288-1351 | F (split, rush) | 0.057 / 2.90; 0.046 / 3.34; 0.036 / 2.21 | 2; the budget halves it, but loses the fighters (3) |
| transform | 256-307 | F (split 77%) | 0.082 / 4.24 | 2 |
| transform | 1240-1297 | L | 0.032 / 1.84 | 1 (headless 1.84 → 1.26; **read: this stretch 3.5 → 4, worse**) |
| collapse | 333-396 | F (split) | 0.047 / 2.95 | 2 |
| ring, three names | 2788-2866 | P | 0.017 / 1.25 | none found (the pan cap gives way) |
| ring, three names | 3152-3211 | F (split, rush) | 0.030 / 1.79 | 2 |
| ring, four names | 2728-2793 | P (one view) | 0.012 / 0.78 | none: near Q |
| signaturedummy RIVAL | 1322-1378 | Q | 0.006 / 0.31 | none (contrast or effect) |
| signaturedummy RIVAL | 3394-3443 | P (split, rush) | 0.049 / 2.44 | 2 |
| signaturedummy PROTAGONIST | 3403-3442 | P (split) | 0.046 / 1.83 | 2 |
| blastdummy PROTAGONIST | 1207-1249 | Q (blast rings) | 0.008 / 0.36 | none (VFX's rings) |
| blastdummy RIVAL | 97-192 | F (rush, one view 69%) | 0.017 / 0.93 | none found |
| blastdummy RIVAL | 1021-1048 | P (split) | 0.019 / 0.54 | 2 |
| plumeice | 201-258, 633-685 | Q / P (one view) | 0.017 / 0.96; 0.019 / 0.98 | none (contrast: snow and crater rim) |
| signaturecity | 1364-1394 | P (cut-in panel, split 42%) | 0.035 / 1.07 | none found |
| ai-4 | 1757-1921 | L | 0.045 / 4.50 | 1 (headless 4.50 → 1.86) |
| ai-39 | 3216-3262 | L | 0.049 / 2.31 | none: the hold doesn't engage (a building or high flight) |
| ai-104 | 723-819 | P (split) | 0.025 / 1.75 | 2 |
| ai-104 | 3180-3425 | F (split) | 0.033 / 3.98 | 2 |
| ai-106 | 3033-3065 | L | 0.086 / 2.85 | 1 (headless 2.85 → 0.83) |
| ai-106 | 3334-3399 | Q-ish (one view) | 0.017 / 1.03 | none |
| ai-PROTAGONIST-98 | 1437-1512 | F (split) | 0.025 / 1.83 | 2 |
| ai-PROTAGONIST-100 | 1631-1705 | F (split 69%) | 0.033 / 2.39 | 2 |
| ai-PROTAGONIST-100 | 2568-2613, 2755-2798 | L | 0.045 / 2.05; 0.018 / 0.77 | 1 (2.05 → 1.75; the second not reached) |
| ai-PROTAGONIST-8 | 497-552 | F (split) | 0.035 / 1.99 | 2 |
| ai-PROTAGONIST-13 | 2371-2419 | L | 0.043 / 2.12 | none: the hold doesn't engage |
| ai-PROTAGONIST-4 | 742-801 | Q | 0.005 / 0.28 | none |
| ai-RIVAL-15 | 2564-2691 | F (split 57%) | 0.023 / 2.11 | 2 |
| ai-RIVAL-29 | 1640-1659 | L | 0.053 / 1.06 | none: the hold doesn't engage |
| ai-RIVAL-29 | 3269-3324 | Q (cut-in panel 93%) | 0.021 / 1.15 | none (the strip) |
| ai-RIVAL-107 | 1521-1578 | F (split) | 0.014 / 0.83 | 2 |
| ai-RIVAL-88 | 1032-1091 | F (split) | 0.026 / 1.56 | 2 |
| ai-RIVAL-88 | 2406-2492 | L | 0.045 / 3.36 | 1 (3.36 → 1.64) |
| ai-RIVAL-100 | 3361-3403 | L | 0.058 / 2.47 | 1 (2.47 → 0.90) |

## The changes, ranked by clips reached against the look they cost

Every one below is already built and on main, off, as a switch. Turning one on under Reduce flashing is a camera-only change, so it is golden-neutral. Measured headless on all 41 clips (`runs/b2f45a59/job3-motion/variants.txt`). The whole-set cost columns are fighter-ticks outside the picture that shows them, and cut ticks: shipped 3,693 and 31.

| Rank | Change | Reaches | Headless gain | Whole-set cost | Look cost |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 (as measured headless; **the one pixel reading went against it**) | **The launch hold under Reduce flashing** (`launch_hold`, held since Orb's 2026-10-19 play; my old park `launch-hold-reduced`) | 6 of 10 L stretches, in 6 clips | worst second 4.50 → 1.86, 2.85 → 0.83, 3.36 → 1.64, 2.47 → 0.90, 1.84 → 1.26, 2.05 → 1.75 | 3,687 off, 34 cuts | **Orb's taste call.** It reverses Orb's 2026-10-19 choice ("the launched body chased, not held then cut") in the default view. The held frame lets him cross it, then one cut at the landing when he's far, and a Reduce-mode cut cross-dissolves (CUT_DISSOLVE_S). |
| 2 | **A later split line under Reduce flashing** (the player's existing "Later" setting as Reduce mode's default) | up to 16 F and 6 P stretches (those with a split) | not measured: the run was stopped for Orb's play | not measured | Fighters go down to about 1/25 of the height before the screen splits, against about 1/18 now. The player can still choose. |
| 3 | The travel budget (`travel_budget`) | every kind but Q: rushcity 2.90 → 1.50, ai-104 3.98 → 1.78, PROTAGONIST-98 1.83 → 0.93 | the largest | **19,703 off, 62 cuts** | Not shippable: fighters leave the picture five times as often, and the cuts double (and dissolve). |
| 4 | The launched pan cap (`reducedPanCap`) | P | at most 7% | none | Not worth it: it gives way to keep the fighter, and leaves the launch shot alone. |
| 5 | The calm layout (`reducedLayoutCalm`), with 1 | the layout changes | small | 10 cuts (fewer) | Already parked for D; it adds little here. |

**The pixel reading so far** (one capture before the stop; `runs/b2f45a59/job3-motion/pixels.txt`): `transform`, whole clip, with the hold: **FAIL 4 / 4 / 4**, where Tools read 3.5 / 3.5 / 3.5 without it. Its launch stretch (1242-1314) reads 4 where it read 3.5, and the split stretch (256-307) reads 3 as before. So the hold made worse the very stretch it lowered headless (1.84 to 1.26 widths in its worst second). The stills (frames 1236 to 1320, kept in scratch) show why. After the beam the launched body leaves the held frame, and so does the other fighter: for about a second the picture is an empty rock slope with two off-screen markers. Speed streaks keep crossing that empty slope. Then one cut jumps from the dark rock to bright grass where he lands. That is a worse look and a full-frame change, so the hold as built doesn't pass the look gate even where it lowers the travel. A hold that keeps the other fighter in, and lands on him without the jump, would be new work, not this switch. The four computer-match L clips, which the hold is aimed at, are not read yet.

## What I'd do, in order

1. **When the EP says Orb is done, change 2 first.** Run its headless pass on all 41 clips (about 11 minutes, three lanes, below normal). If it lowers the F and P travel without losing fighters, read it in pixels on four F clips of different seeds (rushcity, ai-104, ai-PROTAGONIST-98, ai-RIVAL-15). Use a scratch export whose split-line default is "later", plus two of the same clips as shipped, to check my export reproduces Tools' numbers. About two hours of capture, one at a time.
2. **Park change 2 if it reads lower**: in the camera, under Reduce flashing, a "standard" split line acts as "later", and the player's own choice of "sooner" or "later" still wins. A small change to `split_rig.gd` alone, with a same-match side-by-side of the default view in both modes for the look gate.
3. **Change 1 only after its four computer-match clips are read** (ai-4, ai-106, ai-RIVAL-88, ai-RIVAL-100: `hold=1`, no build change). If they go as transform did, drop the hold as built. A hold that keeps the other fighter in the frame and doesn't jump at the landing would be new work. My rebase of `launch-hold-reduced` onto main is built in scratch (a data piece `launchHoldReduced`, the rule switched by `_lh_on()`, no `main.gd` hunk, a one-line grant on Tools' schema). It is unproven and unread, so it isn't parked. If it reads well, it goes to Orb as a clip pair: "on a fast throw, follow close, or hold wide while he crosses?".
4. **Rendering's contrast side is the larger lever.** It reaches the 6 Q stretches and the F and P stretches that no camera change I have reaches, without slowing the chase. I'd ask for it sooner rather than after the rebake.

## Honest estimate

At best, changes 1 and 2 together reach 28 of the 40 stretches. The one reading so far went the wrong way, and the hold as built fails the look gate. I don't expect the camera alone to bring the set under the line. Change 2 is the camera's best remaining chance on the F and P stretches. The L and Q stretches most likely need the contrast.

## Result of the queue (2026-12-09, on f0824e807)

Neither camera lever parks.

- **Change 2, the later split line** (`runs/f0824e80/job3-split-line/`).
  - Headless, it cuts split ticks 14,186 → 11,814, but the seconds over 1 width a second only go 184 → 171.
  - In pixels, on four seeds, two clips don't change, ai-PROTAGONIST-REFERENCE-8 goes 4 → 3.5 and ai-RIVAL-REFERENCE-29 goes 3.5 → 4. ai-43 also gains a new stretch at one size.
  - The stretches that stay over the line are rush chases in a merged or solo frame, and the split line never acts on them.
- **Change 1, the launch hold** (`runs/f0824e80/job3-hold/`).
  - Of its four computer-match clips, three already pass on main. ai-106 gets worse at one size.
  - Dropped as built.

Window 10 changed the fights: four of the clips named above went from FAIL to PASS on shipped main. The clip table above therefore belongs to 86d0af0cb. The next camera step needs a fresh locked read on f0824e807 first. After that, the lever left to try is easing the shared frame's chase of a rush under Reduce flashing. It would need Orb's word, because it slows the chase.
