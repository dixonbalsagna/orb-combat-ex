# What the wider beams cost (beam-width, trial only)

Performance and Platform, 2026-12-01, the EP's brief of 2026-11-30. Read on 6094eb05, main against main + `docs/vfx/pending/beam-width/` (both patches), the `beam_trial` switch on in both.

## Answer

**Over budget on the stage-6 flight frame on the built-in Radeon: +3.8 ms against 1.0 ms.** Inside it in the struggle. No change in the frame time on the RTX.

Added to the average frame, 1280x720, web build, Reduce flashing on. Two rounds each.

| Chip and level | Flight (stage 6) | Struggle (6 against 1) |
| :-- | :-- | :-- |
| Radeon, High | **+3.76 ms** (18.0 → 21.8) | +0.72 ms (10.4 → 11.1) |
| Radeon, Medium | **+3.78 ms** (18.0 → 21.8) | +0.72 ms (10.4 → 11.1) |
| Radeon, Low | **+3.76 ms** (18.0 → 21.8) | +0.60 ms (10.1 → 10.7) |
| RTX, High | -0.02 ms (2.1 → 2.0) | -0.04 ms (2.0 → 2.0) |

- **Budget:** the Look Profile spec, section 6: at most 1.0 ms added at the middle and 1.5 ms at the slow end, on a modest built-in chip at 720p. The flight frame is about 3.8 times the first figure, **with no aura or blast on screen**, which that budget also has to hold.
- **Lower quality levels don't help:** the setting doesn't change the beam's width.
- **The two rounds agree within 0.03 ms.** The median says the same as the mean (flight +3.6 to +3.9 ms).
- **Draw calls are unchanged** (331 flight, 316 struggle). Drawn half-width goes from about 50 units to 176. So the extra time is the area filled; the flight frame shows the beam much larger on screen than the struggle frame does.
- **The slow end (95th percentile):** struggle +0.05 to +0.65 ms, inside 1.5. **Not readable for the flight frame:** on main, more than 1 frame in 20 took about 33 ms with screen sync off, and with the park they didn't, so the difference comes out negative (-9 ms). I haven't found why. The median and the mean are not affected enough to change the answer.
- **RTX:** the whole frame is about 2 ms in both scenes and both arms. It says the extra fits there, not what the extra drawing costs that chip.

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
