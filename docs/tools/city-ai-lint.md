# The city-AI lint (Tools, 2026-12-18)

ADR 0014 and Game Design's rulings of 2026-12-18 (section 1.1): with the city-AI switch on, no fighter's input, AI choice or per-fighter score reads nearness to towns, a fighter's `care`, a hero or villain role, the meters, a swing's target or the shown list. This lint is the static half of that gate. It runs in CI's `data` job (`node tools/lint-city-ai.mjs`, with its self-test `node tools/lint-city-ai-selftest.mjs`). QA's duel read and Encounter's rows are the other half: this proves no NEW read creeps in and that every read left is named, not what a match does with the switch on.

## What it reads

Every tracked `sim/director/**/*.gd` outside `tools/` and `test/` (the `.js` files are the parity oracle), comments cut out. Five kinds of read:

| Kind | What counts |
|---|---|
| care | the word `care` and what is built on it: `care`, `careW`, `CARE_W`, `CARE_R` |
| role | `.role`, `.get("role"`, and the words `"hero"`, `"villain"`, `"rival"` |
| meters | `menace` and `anguish` (and `hasMenace`, `hasAnguish`) |
| towns | `popHist`, `DirLocation`, `livedNear`, `livedMass` |
| backdrop | **only in the computer's input** (all of `ai.gd`, and every function named `ai*`, `_ai*` or `aiInput` in any file): `DirSwing`, `S.swing`, `DirHorde.shown`, `T_SHOWN`, `T_LENS`, `WorldLandmarks`, `nudgeList`, `leanPick` |

`livedNear` stays allowed in a score that is the same for everyone (the open-ground gate, the visit): such a line carries the comment below.

## What allows a read

1. **The comment `# city-ai: <why>`** (a reason of 3 characters or more) on the line or the line above: the read is reachable only with the switch OFF (the old path, deleted after Alpha), or it is the same for every fighter.
2. **The baseline** `tools/city-ai.json` `known`: today's count of unannotated reads per file and kind (the ratchet). A count over it fails; under it warns. `node tools/lint-city-ai.mjs --write` takes the count down after a fix.

`--list` prints every read by owner, file, kind and line (`ok` marks an annotated one); `--json` the same as data.

## Today (2026-12-18, main df8020ccd)

63 unannotated reads in 13 of 54 files, all Encounter's: `launch.gd` 20, `brawl.gd` 12, `location.gd` 6 (the whole file goes with the roam), `sigafter.gd` 5, `swing.gd` 6, `beam.gd` 3, `beam_space.gd` 3, `beamplay.gd` 2, `grapple.gd` 2, `relief.gd` 1, `ai.gd` 1 (`DirLocation.roam`), `data.gd` 1, `exchange.gd` 1. **The computer's input reads no swing target and no shown list today** (the backdrop kind is 0), so that half of the rule is already kept; the wall lean (`walk.gd` `aiLean`) reads only a standing building. Two reads are not role in the hero or villain sense and are for Encounter to annotate or move: `brawl.gd` `idleDummy` (`f.role`, the training dummy's skip list) and the meters in `beam.gd` and `beam_space.gd` (zeroed since Orb's decision 6, code to go after Alpha).
