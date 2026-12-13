# Parked: anim_check in parts, and a short set for every push (2026-12-12)

The EP's brief and decision: in CI, in Orb's state, `anim_check` was still going at 27 minutes when its job hit the limit. The whole check now runs nightly as five parts side by side, every push runs a short set, and any change to `render/anim` still runs the whole check before it is parked. `anim-parts.patch` changes `anim_check.gd` and one row of `render/anim/README.md`. No game code, data or poses.

## How it works

- **One list.** `SECTIONS` names every section once, in the order a whole run does them; a run with no argument walks all of it. A new section is added there and nowhere else, and lands in a part by itself.
- **`--part=i/n`** runs the i-th of n stretches of that list, balanced by the seconds in `SECONDS`. Stretches, so a section keeps the neighbours it has in a whole run.
- **`--set=push`** runs the named list `SETS.push`, in the list's order.
- **`--parts-selftest`**, no match and no scene (16 s with startup): every `_test_` function is listed or called by another; the parts of every n from 1 to 8 are each section exactly once and in order; every name in a set is a section; broken splits and sets are caught.
- Each run ends on its own verdict (`ANIM CHECK PART 2 OF 5: 0 failed`, `ANIM CHECK SET PUSH: 0 failed`) after its own count of checks; a run that checks nothing fails. Each section prints its seconds and checks.
- `_test_bends_live` and `_run_live` are deleted (in no run since 2026-10-17; the nine-cell bends section guards the same limits).

## Where the time goes

Whole run here: 30 minutes (Orb's state and main's data alike), so about 60 on CI. No section takes most of it. The biggest, in seconds: match seed 12345 132, match seed 4 116, horde_poses 98, snap_poses 92, air_arrival 83, grip 76, recoil 66, target_body 65, horde_strikes 57, ground_motion 54. The two seed sections are left as they are (four whole matches each).

## Proof

Every run in Orb's state unless said, two at a time, below normal. "Here" includes about 30 s of startup.

| Run | Seconds here | About on CI | Sections | Checks | Failed |
| :--- | ---: | ---: | ---: | ---: | ---: |
| whole, Orb's state | 1862 | 62 min | 120 | 11732 | 0 |
| whole, main's data | 1853 | 62 min | 120 | 12072 | 0 |
| part 1 of 5 | 411 | 14 min | 16 | 10749 | 0 |
| part 2 of 5 | 395 | 13 min | 37 | 279 | 0 |
| part 3 of 5 | 429 | 14 min | 15 | 15 | 0 |
| part 4 of 5 | 416 | 14 min | 15 | 130 | 0 |
| part 5 of 5 | 353 | 12 min | 37 | 559 | 0 |
| set push | 363 | 12 min | 62 | 11117 | 0 |

- The five parts hold all 120 sections once, and every section's check count equals its count in the whole run. So do the 62 of the set.
- Both whole totals equal the old check's (11732 and 12072). The whole runs were made before the set was added and the live scan deleted; the parts and the set were run again on the final file.
- The self-test went red on: an unlisted function, a section listed twice, and a listed name that is no function (21 rows). `--part=4/3`, `--set=nightly` and `--set` with `--part` are refused.

## The push set

| Section | Seconds | Why it is in |
| :--- | ---: | :--- |
| horde_poses | 98 | The pack's tells, falls and the roof arc: Encounter's phases, World's roof and Simulation's flight slots land here |
| target_body | 65 | The body turns and nods to Encounter's target, the part of Pile-On changing most |
| horde_strikes | 57 | A player's blows on the pack from Encounter's throw and timing; a kept-target change broke these staged blows |
| horde_carry | 28 | A felled body carried to a flight slot: Simulation's and Encounter's slot numbering |
| charge_plant | 10 | The planted charge reads the ground; World's well broke it |
| intro_real | 5 | A real match's opening: World's planet and the game's own scene |
| 56 others, under 3 s each | about 60 | Most read data or cues that others edit, and leaving one out saves nothing |

Left to the nightly: the two seed matches (116 and 132 s), air_arrival (83 s, one World feature that seldom changes), flurry_half and grunt_shrug (50 and 46 s, one Encounter cue each). The cost of that: seed 4's contact row is one that another director's switches have broken, and a push no longer reads it.

## Limits

- The CI minutes are these seconds doubled, not measured. Parts 1, 3 and 4 are within a minute of 15, and the set is at its 12. If the first CI run is over: six parts (the longest about 329 s of sections), and drop `target_body` from the set (65 s).
- `SECONDS` is one run on this PC. It only balances the parts; a stale value cannot lose a section.

## For Tools

All in Orb's state (`node tools/orb-state.mjs .` first, after the checkout), after an import. `A` is `"$GODOT" --headless --path . --script res://render/anim/tools/anim_check.gd`.

Every push:

```
node tools/gate.mjs --verdict -- A -- --parts-selftest
node tools/gate.mjs --verdict -- A -- --set=push
```

Nightly, five jobs side by side, `i` from 1 to 5:

```
node tools/gate.mjs --verdict -- A -- --part=$i/5
```
