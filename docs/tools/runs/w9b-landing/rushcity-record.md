# Park: rushcity's nightly record, re-recorded (Tools, 2026-12-07)

`rushcity-record.patch` (sha1 9156ce12364a) changes `tools/flash/nightly-baseline.json` and one check in `tools/flash/nightly-ci-selftest.mjs`. Base: fdc0ed4dc. Landing needs the EP's word, as every value in that file does.

| Clip | Recorded now (primary / red / area-15% / 2 s) | New |
| :--- | :--- | :--- |
| rushcity-normal | 3 / 0 / 3 / 2.5 | 2 / 0 / 2 / 1 |
| rushcity-reduced | 3 / 0 / 3 / 2 | 2 / 0 / 2 / 1 |

The three scheduled nights:

| Night | Commit | Both modes (primary / area-15% / 2 s) |
| :--- | :--- | :--- |
| 2026-12-05 | 59ddae54 | 2 / 2 / 1 |
| 2026-12-06 | 6d2874cd | 2 / 2 / 1 |
| 2026-12-07, run 47858305334 | b8d8eeba | 1 / 1 / 1 |

**Not what was asked for exactly.** The plan was three nights on window 6's main. The third night ran on b8d8eeba, which also holds windows 7 and 8, and the match moved. It read better, so the new record is the highest of the three (2 / 2 / 1) and all three nights are green against it. Window 9 (fdc0ed4dc) has had no night yet.

**Tested:** `nightly-ci-selftest.mjs` on a scratch copy of HEAD with the patch: 56 checks ok. `git apply --check` passes on HEAD; no CR.

## The same night's other readings

Three clips read worse than recorded. All pass the check itself, and this patch does not touch them: a value is not changed to follow a clip that reads worse without the EP's word.

| Clip | Recorded (primary / area-15% / 2 s) | 2026-12-07 on b8d8eeba |
| :--- | :--- | :--- |
| collapse-reduced | 1 / 1 / 0.5 | 1.5 / 1.5 / 1 |
| collapse-normal | 2 / 2 / 1 | 1.5 / 2.5 / 0.5 |
| signature-reduced | 1.5 / 1.5 / 0.5 | 0.5 / 1.5 / 1 |

The cause has not been looked into.
