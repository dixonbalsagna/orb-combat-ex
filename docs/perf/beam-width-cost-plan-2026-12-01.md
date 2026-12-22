# The cost of the wide beams after VFX's cut: plan and what it needs (A-PERF-05)

Performance and Platform, 2026-12-01, for the EP (next-jobs Performance 1). **Prepared and checked headless; not timed** (it needs a quiet PC: the machine is at 100% load with 26 Godot processes as this is written).

## What changed since the first reading

The wide beams landed in main (54bda7af, 03:30). "Main without them" no longer exists, so the reference is made: a scratch tree where `VfxBeamWidth.on()` returns false, so every beam keeps its old width and all else of the landing stays (`prepare2.mjs`). Four web builds of eed10810:

| Arm | What it is |
| :-- | :-- |
| off | the wide beams not drawn (scratch stand-in for the old look) |
| wide | main as it is |
| cost | main + VFX's `beam-width-cost` (a wide beam works out only what shows; Low and Medium now save) |
| carry | cost + VFX's `carryon-look` (the carry-on is seen and ends in a burst) |

Both parks apply on main in that order. Headless: the same sim hash in every arm, in all cases (`runs/eed10810/beam-width-cost/`). The "off" arm reproduces the old 51-unit beam and the others 176.

## What it will answer

- **wide - off** should come back near the +3.76 ms of the first reading (it checks the reference).
- **cost - off** is what is left after VFX's cut, against 1.0 ms mean; **cost - wide** is what the cut saves. Medians are printed beside the means (the 95th percentile of a sync-off reading near 16.7 ms is false; `beam-width-2026-12-01.md`).
- **Where the cost sits:** BeamView's three prisms (sheath, body, core) left out one at a time, and BeamView hidden. VFX's next steps if the cut still misses are "no glow under the body" and "three layers as one"; these runs price them before anyone builds them.
- **The stream:** Orb's trial build has `beam_segments` on as well as `beam_trial` (`build-record.txt` of 8da9da50). The first reading had only `beam_trial`. The stream is read as well.
- **carryon-look:** cost against carry on the frame where the carry-on shows (the beam 0.7 s old).

## What it needs from the EP

| Slot | Runs | About | What |
| :-- | --: | --: | :-- |
| 1 | 48 | 45 min | the asked cells (built-in at three levels, flight and struggle, two rounds; card High) and the stream |
| 2 | 18 | 20 min | the layers, BeamView hidden, the carry-on |
| 3 | 1 | 5 min | the press-to-picture probe on the exported program (`docs/perf/latency/`) |

Quiet means: no other capture browser, load at most 50%, under 8 Godot processes, no other session starting heavy runs. The runners wait for it themselves and mark a run invalid if it fails.

`node docs/perf/tools/beam-width/matrix-cost.mjs --off <S>/x/prev/build/site --wide <S>/x/head/build/site --cost <S>/y/head/build/site --carry <S>/y/prev/build/site --out <S>/runs --only a-` (then `--only str-`; slot 2: `--only lay`, `--only hid`, `--only car`), then `tabulate-cost.mjs <S>/runs`. `--list` prints all 66.

## The cut

VFX has proposed one (its saving is counted by hashes, not timed). This reading times it. What I propose to VFX and Rendering after the numbers: take the first of VFX's "if it still misses" steps whose layer the attribution shows costs the most, and nothing else; the look gate (ADR 0010) applies to either. No cut is proposed before the numbers.
