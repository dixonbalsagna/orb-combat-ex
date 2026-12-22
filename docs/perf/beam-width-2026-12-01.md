# What the wider beams cost (beam-width, trial only)

Performance and Platform, 2026-12-01, the EP's brief of 2026-11-30. Read on 6094eb05, main against main + `docs/vfx/pending/beam-width/` (both patches), the `beam_trial` switch on in both.

## Answer

**Over budget on the stage-6 flight frame on the built-in graphics: +3.8 ms against 1.0 ms.** Inside it in the struggle. No change in the frame time on the card.

Added to the average frame, 1280x720, web build, Reduce flashing on. Two rounds each.

| Chip and level | Flight (stage 6) | Struggle (6 against 1) |
| :-- | :-- | :-- |
| Built-in, High | **+3.76 ms** (18.0 → 21.8) | +0.72 ms (10.4 → 11.1) |
| Built-in, Medium | **+3.78 ms** (18.0 → 21.8) | +0.72 ms (10.4 → 11.1) |
| Built-in, Low | **+3.76 ms** (18.0 → 21.8) | +0.60 ms (10.1 → 10.7) |
| Card, High | -0.02 ms (2.1 → 2.0) | -0.04 ms (2.0 → 2.0) |

- **Budget:** the Look Profile spec, section 6: at most 1.0 ms added at the middle and 1.5 ms at the slow end, on a modest built-in chip at 720p. The flight frame is about 3.8 times the first figure, **with no aura or blast on screen**, which that budget also has to hold.
- **Lower quality levels don't help:** the setting doesn't change the beam's width.
- **The two rounds agree within 0.03 ms.** The median says the same as the mean (flight +3.6 to +3.9 ms).
- **Draw calls are unchanged** (331 flight, 316 struggle). Drawn half-width goes from about 50 units to 176. So the extra time is the area filled; the flight frame shows the beam much larger on screen than the struggle frame does.
- **The slow end (95th percentile):** struggle +0.05 to +0.65 ms, inside 1.5. **Not readable for the flight frame:** on main it comes out 33 ms against the park's 23, a timing artefact (below). Read the mean or the median there.
- **Card:** the whole frame is about 2 ms in both scenes and both arms. It says the extra fits there, not what the extra drawing costs that chip.

## The 33 ms frame on main (follow-up, the same day)

**It is how the browser times frames with sync off, not work in the game.** Six more runs on the built-in graphics at High, every frame time kept (`tools/beam-width/tail.mjs`; `runs/6094eb05/beam-width/tail.txt` and `tail-*.json`).

| Arm and window | Typical frame | Frames over 28 ms | Frames under 12 ms |
| :-- | --: | --: | --: |
| main, 1152x648 | 16.7 ms | 105 of 360 | 106 |
| main, 1280x720 (two runs) | 18.0 ms | 28 and 29 | 28 and 29 |
| park, 1152x648 | 19.8 ms | 3 | 3 |
| park, 1280x720 | 21.9 ms | 0 | 0 |
| main, 1600x900 | 22.0 ms | 2 | 2 |

- **Every long frame has a short one against it:** at 720p, about 3 ms and then about 33, together two ordinary frames. No time is added; the mean stays put.
- **It follows the frame's length, not the arm.** It is common when a frame costs about one 60 Hz refresh (16.7 ms) and nearly gone from 20 ms up, with or without the park. I infer that the browser's frame timestamps still lean on a 60 Hz clock with sync off; I haven't traced the browser.
- **Needed:** nothing in the game. When a vsync-off reading's typical frame is within about 2 ms of 16.7, don't use its 95th percentile (now in `budgets.md`). It says nothing about play with sync on.

## Not read

- The other 24 runs in the plan: 1920x1080, the beam as a stream, the beams hidden, normal flashing, tier 2. The EP asked for them only if the first 32 sat near budget.
- **At 1080p I expect it to cost more** (2.25 times the pixels). Not measured.
- The Windows build, a second PC, and auras or blasts in the same frame.

## For VFX

If the wide beams stay, the thing to cut is how much is drawn per pixel across the new width (the see-through body and its glow), not draw calls. Which layer costs what is not measured; the "beams hidden" runs would give the beam's whole share, and a run per layer would need scratch hooks I haven't written.

## How it was read

- A frozen frame drawn 360 times with vsync off; each pair froze on the same tick (flight 190, struggle 266). Headless proof of the same sim state in both arms: `runs/6094eb05/beam-width/scene-check-*.txt`.
- The scenes are staged (positions and power held): `tools/beam-width/`.
- 32 of 32 runs valid: no other capture browser, load 36% at most. Some round 1 runs had up to 6 Godot processes of other sessions; round 2 ran with none and agrees.
- All runs: `runs/6094eb05/beam-width/runs.txt`; the table: `table.txt`. Saved frames show the fighters and stay in scratch.
