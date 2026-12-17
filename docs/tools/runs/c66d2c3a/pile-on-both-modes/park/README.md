# The flash set reads every Pile-On clip in both modes (Tools, 2026-12-17)

**Brief (EP):** Rendering found that the Pile-On clips were read with Reduce flashing on only, and that `pileon-scatter-night-2p` FAILS with it off. Read every Pile-On clip in both modes like the duel clips, mark the normal-mode failures as known with Camera as owner, catch a new fail, and measure the added time.

Apply: `git apply docs/tools/pending/pile-on-both-modes/pile-on-both-modes.patch` (checked on the shared tree; 0 CR bytes). Frozen until the EP commits it.

## What it changes
- `tools/flash/clips.mjs`: each Pile-On clip makes two jobs, `<id>-normal` and `<id>-reduced` (20 ids, was 10). `--only pileon1,pileon2,pileon2apart,pileon2scatter` takes both. The release pass and the gate now need both when the build carries Pile-On (`release-pass-selftest` expects both as `notRead` on a build without Pile-On). `safety-read.mjs` still reads the reduced mode only, on purpose.
- `tools/flash/sources.json`: every clip says what each mode reads. The clip's own fields are the reduced mode's, a new `normal` object the normal mode's. A clip marked fail names an `owner` and `read` (the primary count when marked).
- NEW `tools/flash/known-fails.mjs` (+ `known-fails-selftest.mjs`, 16 checks, with a planted new fail): judges a folder of `summary.json` files against that list. pass/pass ok; fail/fail KNOWN with its owner (WORSE, exit 1, if the primary rises more than 0.5 over `read`); pass expected but fail NEW FAIL (exit 1); fail expected but pass is a good-news note; not read exits 2 unless `--partial`. A clip over the line stays FAIL whatever the list says; the mark only names whose it is.
- `.github/workflows/ci.yml` (`data` job): the self-test and `known-fails.mjs --check` (the list is whole: both modes marked, each failing one with owner and `read`). Step names are quoted.
- `docs/tools/flash-check.md`: a new section.

## Measured on c66d2c3ab (Orb's-state Web export, hardware rendering, below-normal priority, load before each read 9 to 47%, after 20 to 59%, jobs 1, 4 readings per clip)
| clip (normal mode) | verdict | primary | area-15% | 2 s memory | seconds |
|---|---|---|---|---|---|
| scatter-night-2p | **FAIL** | 5 (both sizes) | 5 | 3 | 562 |
| apart-night-2p | **OVER GATE** | 3 (1024x768) | 3 | 2.5 | 625 |
| town-night-1p | PASS | 2 | 2 | 1 | 621 |
| town-night-2p | PASS | 2 | 2 | 1.5 | 621 |
| town-noon-1p | PASS | 2.5 | 3 | 2 | 618 |
| town-noon-2p | PASS | 1 | 2 | 1 | 695 |
| towers-night-2p | PASS | 1 | 2 | 1 | 647 |
| sky-night-2p | PASS | 0.5 | 0.5 | 0.5 | 607 |
| town2-night-2p | PASS | 1.5 | 1.5 | 1 | 666 |
| flight-1p | PASS | 2 | 2.5 | 2 | 775 |

Marked as known failures with Camera as owner: `scatter-night-2p-normal` (read 5) and `apart-night-2p-normal` (read 3). The other eight normal reads are marked pass. `known-fails.mjs` on these ten rows: exit 0, 2 known failures.

## Added time
- **Gate (run-pixels, one clip at a time):** 562 to 775 s a clip, about 10.5 minutes on average, so **about 105 minutes for the ten added normal-mode clips**, 3.5 hours for all twenty. The reduced reads were already in the set.
- **CI:** the list check and the self-test, a few seconds in the `data` job. CI reads no pixels: it has no Chrome step and no Web export in Orb's state, and a read is about 10 minutes a clip with hardware rendering and hours with software rendering on a runner.
- **Nightly:** not changed. It reads ten fixed clips as windows with software rendering (2,600 to 12,600 s a window). Adding any Pile-On clip needs an Orb's-state export in that job and each added window is a multi-hour runner job against the 300-minute cap. **The EP's call**: my advice is to add only `scatter-night-2p-normal` and `apart-night-2p-normal` windows once the cost of one is measured on a runner; the list check in CI already catches a list that has drifted.

## DECISIONS (mine, to confirm)
- The normal mode's expectations come from my reads on c66d2c3ab. The reduced mode's `read` numbers are the worst readings quoted in each clip's `why` (taken before today); I did NOT re-read the ten reduced clips (another 100 minutes), so a reduced clip marked fail may now read PASS: `known-fails.mjs` prints that as good news, not a failure.

## RISKS
- **Differs from Rendering's finding:** the brief says every two-player clip fails in normal mode on 3a3f3094c. On c66d2c3ab, reading the same clips at both sizes with the same tools, only scatter (5, reproduced) and apart (3) are over the line; town-night-2p, town-noon-2p, towers-night-2p and town2-night-2p read 1 to 2. Rendering's numbers (docs/rendering/runs/3a3f3094c/lead-recut/) were not in the repo when I measured. The two commits since 3a3f3094c are an Encounter hold change and docs, so I do not know why they differ; if Rendering read with different words or a different export, the list is wrong for them. Worth a look before the marks land.
- A read taken on a saturated PC is void; the load samples were 9 to 59% (the last, apart, 39 before and 59 after, one sample above 50), not above the 60% line.

## NEEDS FROM EP
- Commit the park. Say whether the nightly takes the two known failures as windows.
- Camera owns the two marks; tell them their numbers are in `sources.json`.

## NEXT
Idle on this. On the EP's word: re-read the ten reduced clips on HEAD (about 105 minutes) to refresh the reduced marks.
