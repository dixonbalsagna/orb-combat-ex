# The scene comparison tool (Tools, 2026-12-21)

**Land span-events first: this patch is cut on top of it (both edit the plan's table and `ci.yml`).** For the EP, step b of `docs/tools/scene-comparison-plan.md` (Legal's RL-451 and RL-298 (3)). One patch, `picture-check.patch`: new `tools/flash/picture-check.mjs` and `tools/flash/picture-check-selftest.mjs`, one CI step beside the safety-read self-test, and the plan's row b marked built. It applies on today's tree (0 CR bytes by node count) and is frozen until you commit it. **No runner, no browser, no dispatch.**

## What it does

`node tools/flash/picture-check.mjs --frames <the reading's frames> --ref <reference pictures ref-<tick>.png> --clip <clip.json> [--search 30] [--offset n] [--paint x,y,w,h]`

- A reference picture is named for the tick of play it shows; the reading's frame is `matchFrom + offset + tick` (one movie frame a tick).
- The **offset is searched** (plus or minus 30 frames) on twelve sample ticks and must be clearly the best (its mean difference under 0.7 of the median offset's), or it prints "could not compare" (exit 2): a recording that is one still picture, or not the same play, is never a pass. Two sizes, or missing reading frames, also "could not compare".
- Both pictures are shrunk to 64 by 36 tiles; a tile **differs** by more than 0.12 in any colour channel; a second **differs** when a connected patch of at least 6 differing tiles (lone tiles are the two drawings' noise) is present. The verdict counts the differing seconds, and the output is numbers only (seconds compared, differing, largest patch, the three worst ticks): no picture, path or pixel is printed.
- **Controls** (plan section 4 (5)): `--paint` blanks a block of every reading picture in memory; `--offset` reuses the alignment of the reading itself, so a control reference (buildings hidden, beam effect off) is not realigned onto its own difference. Each control must differ.
- **Not calibrated.** The tile, patch and failing-second numbers are guesses until step d sets them on real pictures from a runner; until a commit flips `CALIBRATED`, every verdict says "not calibrated (it would read as ...)" and exits 3, so **no pass is claimed**. Exit 1 differs, 2 could not compare, 3 not calibrated.

## Checked

`node tools/flash/picture-check.mjs --self-test`: 16 checks on made pictures: shrinking; a lone tile is no patch, a block is, diagonals do not join; a dimmed copy is the same scene; a painted-out building, a reference without the building, and one without the beam each differ; the offset search finds the made offset (7) and refuses a still scene; the verdict's words; the command end to end on made PNG files (the same scene aligns at 7 and is "not calibrated", the three controls differ, with the beam control differing at exactly its two ticks, two sizes and a still recording are "could not compare", and no output line holds a picture). Workflow lint, shell lint and script table ok; content screen 0.

## Open

- Step d's calibration needs the runner and the Rendering/VFX words for "buildings hidden" and "beam effect off" in the reference build; two reference captures of the same scene must pass before the numbers are set.
- A real run may show the tile or patch numbers need a per-scene setting; the controls decide that, not this self-test.
