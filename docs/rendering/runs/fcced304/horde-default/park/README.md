# Rendering's 21 checks name "horde" (park, not landed)

**What it fixes.** In Orb's state `data/fight/horde.json` has `enabled: true`, so a match setup that names no `"horde"` plays a Pile-On (`sim/core/sim.gd`, `_mSetupsA`). Tools' lint (`tools/lint-horde-default.mjs`, docs/tools/horde-default-lint.md) lists 21 of Rendering's checks in `render/tools/` that do this. Each of them means a duel. This patch makes each one say `"horde": false`, so it plays the same duel on main's data and in Orb's state.

- **Files.** `horde-default.patch`: the 21 checks (31 lines) and Tools' baseline `tools/horde-default.json` with the 21 `render/tools/` entries taken out of `known` (94 to 73).
- **sha1** `0256639071fe`, 0 CR, 22 files, 31 insertions and 52 deletions.
- **Applies** to HEAD 8db2be9bb (checked on a scratch export of that commit, `git apply --check`, then applied there; the json parses, 73 known, none in `render/tools/`). Nothing in `render/tools/` or the json changed between fcced3040, where it was run, and 8db2be9bb.
- **Grant needed.** `tools/horde-default.json` is Tools' file. Audio (3330f43e2) and World (b15bc3c95) took their entries out the same way under Tools' grant. Without the json lines the patch still works, and the lint only warns that 21 listed scripts are now clean.

## How each check names it

Every first changed line carries the comment `# a duel: a setup that names no "horde" plays a Pile-On in Orb's state`.

| Check | Change |
| :-- | :-- |
| after, depth, lane, open, patch, shape | the literal setup gets `"horde": false` (depth and open: both matches; lane and patch: both calls) |
| drawn | `{"planet": 7, "touch": 3, "intro": "skip", "horde": false}` |
| props | `_setup()` returns `"horde": false` with the rest |
| match_recorder | its four `new_match` setups get `"horde": false` |
| hud_words | `SimCore.newMatch(S, 4, {}, {"horde": false})` |
| cover_water, lake_water | `setup.merged({"horde": false})` |
| sweep | `(setup as Dictionary).merged({"horde": false})` (was `.duplicate()`) |
| feet | `({"planetSize": SIZE} if SIZE != "" else main._match_setup(seed)).merged({"horde": false})` |
| cue, flash, flight, ground, ground_link, sky, stage | `main.start_match(seed, ai, main._match_setup(seed).merged({"horde": false}))` (ground: three calls, sky: two) |

**Why `main._match_setup(seed)` for the last group.** These checks called `start_match` with no setup. They all set `main.manual = true`, and in manual mode `_match_setup` (`render/core/main.gd`) returns the planet and slots parts with no horde key, which is why they played a Pile-On in Orb's state. Passing that same setup back with `"horde": false` keeps everything else equal. The only other thing a passed setup changes is that `start_match` doesn't remember it (`own` is false), and remembering only writes the intro file, which returns early when the setup has no intro. `Dictionary.merged` is already used in `clip_digest.gd` and `parity.gd`.

## Proof

All runs were one at a time, at below-normal priority, with fresh run data and a 2400 s limit each, through `tools/godot-run.sh`. The full lines are in `results.txt`.

| Run | Passed | Failed |
| :-- | :-- | :-- |
| 1. This patch, main's data | 21 of 21 | none |
| 2. This patch, Orb's state | 21 of 21 | none |
| 3. HEAD's own 21, Orb's state (before) | 13 of 21 | 8 |

Runs 2 and 3 differ only in the patch, so the 8 that failed before (run 3) failed on the Pile-On:
- hud_words: 7 FAIL lines;
- patch, open, after: 3 each;
- sky: 5;
- flight, sweep: 1 each (no one fled; no building changes to find);
- depth: never finished and was stopped at the 2400 s limit (with the patch it passes in Orb's state).

By the setup path, the 13 that passed before also played a Pile-On in Orb's state, just not one that broke what they test (read from the code, not counted in the runs). With the patch they test the duel they were written for.

**Lint.** The lint's own `findMisses`, run on the 21 patched copies: 0 of 21 miss (HEAD's copies: 21 of 21 miss).

**Orb's state** was set on each scratch tree by the repo's `node tools/orb-state.mjs <tree>` (28 keys of 25 rows, 0 wrong; `horde enabled true`).
