# The city-AI lint (Tools, 2026-12-18)

ADR 0014 and Game Design's rulings of 2026-12-18 (section 1.1): **with the switch `plain_fight` on** (`data/director/plain_fight.json`, read through `DirPlainFight.on()`), nothing in `sim/director` reads a fighter's `care`, role or meters, `popHist`, `livedNear`, `livedMass` or `DirLocation`; the computer's input reads no building, town, swing place or shown list; and `forms.gd` takes no fill from a wreck. This lint is the static half of that gate. It runs in CI's `data` job (`node tools/lint-city-ai.mjs`, with its self-test `node tools/lint-city-ai-selftest.mjs`). QA's duel read and Encounter's rows are the other half: the lint proves no NEW read creeps in, that every read left is named, and that a read the switch turns off sits on the old path.

## What it reads

Every tracked `sim/director/**/*.gd` outside `tools/` and `test/` (the `.js` files are the parity oracle), plus the function `wrecked` of `sim/core/forms.gd`. Comments are cut out. Kinds of read:

| Kind | What counts |
|---|---|
| care | the word `care` and what is built on it: `care`, `careW`, `CARE_W`, `CARE_R` |
| role | `.role`, `.get("role"`, `_persOf` (a fighter's personality, from care), and the words `"hero"`, `"villain"`, `"rival"` |
| meters | `menace` and `anguish` (and `hasMenace`, `hasAnguish`) |
| towns | `popHist`, `DirLocation`, `livedNear`, `livedMass` |
| backdrop | **the computer's input only** (all of `ai.gd`, and every function named `ai*`, `_ai*` or `aiInput` in any file): `DirSwing`, `S.swing`, `DirHorde.shown`, `T_SHOWN`, `T_LENS`, `WorldLandmarks`, `nudgeList`, `leanPick` |
| buildings | **the computer's input only:** `S.buildings`, `WorldStructures`, `WorldCollateral`, `WorldBrunt`, `DirWalk`, `_read(`, `wall(` |
| wreck | every line of `SimForms.wrecked` (Witness's fill from a wreck) |

## What allows a read

1. **The switch's off path.** A read reachable only with `plain_fight` off is the old path and is not counted. The forms the lint knows (`sw` is `DirPlainFight.on()` or a local name for it, `var plain := DirPlainFight.on()`):
   - inside `if not sw:` (and `elif not sw:`), or `if not sw and ...:` (its condition too); inside `if x and not sw:` the body only
   - the `else:` of a plain `if sw:`
   - the rest of a block (a function included) after `if sw:` whose body returns: `if sw: return ...` is a guard clause
   - a ternary: `a if not sw else b` (a), `a if sw else b` (b)
   Anything else (`if x or sw:`, a switch read through another call) is not understood; use the comment.
2. **The comment `# city-ai: <why>`** (3 characters or more) on the line or the line above: the read is the same for every fighter (the open-ground gate's `livedNear`, the visit), or off for a reason the forms above can't say.
3. **The baseline** `tools/city-ai.json` `known`: today's count of reads that are neither of those, per file and kind (the ratchet). A count over it fails; under it warns; `node tools/lint-city-ai.mjs --write` takes it down after a fix.

`--list` prints every read by owner, file, kind and line (`off` marks one on the old path, `ok` an annotated one); `--json` the same as data.

## Today (2026-12-18)

The switch is not in the code yet, so nothing is guarded: **88 reads in 15 of 55 files**, 63 of them as the first run counted (care, role, meters, towns), 10 of the computer's input reading buildings (`brawl.gd` 4, `grapple.gd` 1, `walk.gd` 1 with `aiLean`'s `_read`, and the rest `livedNear` through `WorldStructures`), 3 more `_persOf` role reads, and `forms.gd`'s `wrecked` 15 lines. All Encounter's except `forms.gd` (Simulation's, with a grant). The computer's input reads no swing target and no shown list. Two reads are not hero-or-villain in spirit and are Encounter's to annotate or move: brawl.gd's `idleDummy` (`f.role`, the training dummy's skip list) and the meters in beam.gd, beam_space.gd and beamplay.gd (zeroed since Orb's decision 6; code goes after Alpha). When Encounter lands the switch, each old-path read goes behind one of the forms above and the baseline is written down; the list only gets shorter.
