# Golden window 6: the certified target (Simulation, 2026-12-04)

**For the EP's landing of window 6** (Game Design's ruling: `docs/design/rulings-2026-12-04.md`, the window 5 wave read).

- **The golden:** `golden-target.json`, sha256 **`2d3a2e23b910459e969f80c01801d4282a191ee9d045f258f1df1662a18469d1`**. It goes to `sim/core/test/golden.json`, in place of window 5's `dccd3be8…`.
- **Certified:** the same file from a cold and a warm data folder, and parity passes against it.

## The tree

A scratch git tree of main 709d896c, one commit a piece, in the EP's order. The final tree is commit `bca48b5` there.

| # | Piece | Patch | Owner | sha1 |
| ---: | :--- | :--- | :--- | :--- |
| base | ceil-flatten (lands first, with s477) | `docs/sim/pending/ceil-flatten/ceil-flatten.patch` | Simulation | ff8c482d |
| base | its CI line | `docs/tools/pending/ceil-flatten-ci/ci-line.patch` | Tools | |
| 1 | brink-act, the raise only | `docs/sim/pending/brink-act/brink-act.patch` + `grant-tools-brink-act.patch` | Simulation, Tools | ee9f8f82, f60dc000 |
| 2 | crater-flatten-rest | `docs/world/pending/crater-flatten-rest/crater-flatten-rest.diff` + `grant-rendering-lift.patch` | World, Rendering | 50f753c7, 848970f1 |
| 3 | brawl-end-cue | `docs/director/pending/brawl-end-cue/brawl-end-cue.patch` | Encounter | |
| 4 | medium-perfect **0.35** | `docs/director/pending/medium-perfect/medium-perfect-035.patch` (the EP's grant; it replaces 0baef58e) | Encounter's, re-cut by Simulation | 078711d1 |
| 5 | L4 260 | `docs/sim/pending/l4-260/l4-260.patch` | Simulation | fd8345c2 |
| with 5 | `ground_check`'s re-pin | `docs/sim/pending/l4-260/grant-world-ground-check-w6.patch` | **World (grant)** | b15663a6 |

- Every patch applies in this order with `git -c core.autocrlf=false apply`.
- **The re-pin is needed for World's checks.** It changes no golden: `ground_check` pins its own gen 1 hashes, not the golden's.

## Before certifying: Game Design's in-window read (the ruling's step)

- **The read:** QA's `qa/godot/wave_read.gd`, computer against computer.
- **The seeds:** 1001 to 1012 in both seatings, 24 a cell: QA's first block of the window 5 wave read.
- **The arms:** the six trial switches off, and on with `tools/trial-switches.mjs`'s own `applyRows` (each run's `WAVE_RUN` line confirms its arm).
- **The quantiles:** QA's (`qa/wave-read.js`: the sorted value at floor(p × n)).
- **The records:** `records/in-window/`.

| Cell | perfectMul 0.30 (Encounter's patch): median / p10, s | perfectMul **0.35**: median / p10, s | The ruling's rows |
| :--- | :--- | :--- | :--- |
| Medium, switches off | 359 / 279 | **363 / 314** | median 360 to 480; p10 300 or more |
| Medium, switches on | 362 / 261 | **343 / 278** | |
| Hard, switches off | 462 / 398 | (not re-read: the number is Medium's) | |
| Hard, switches on | 477 / 427 | | 510 or less |

- No match reached the time cap or the wall clock.
- **L4 stays 260:** Hard on is 477, under 510.
- **`perfectMul` went to 0.35,** the ruling's second step: at 0.30 Medium's p10 was 279 and 261.
- **At 0.35:** 314 and 278. The EP counted that as near 300 for this window, and QA's full read after landing settles the on arm's median (343, under the 360 band).

## Certification

**How the runs were made:**
- an export of the final tree;
- the tree's own `godot-run.sh`, headless, below-normal priority;
- a new data folder per run (the warm golden reuses the cold one's);
- at most three Godot jobs at once.

| Run | Result |
| :--- | :--- |
| the golden, cold then warm | **one file**, sha256 `2d3a2e23…`; 9 matches, 166,856 ticks (window 5: 161,500) |
| the base alone (main + ceil-flatten + its CI line) | **main's `dccd3be8…` to the byte:** ceil-flatten is exact |
| parity through `tools/gate.mjs`, against the target | **exit 0, 89 rows, 0 FAIL, the golden check passed** |
| Rendering's 15 | **15 of 15 exit 0** |
| World's checks (`tools/world-checks.mjs --list`: 110, each through `gate.mjs --verdict`) | **110 of 110 with the re-pin.** 109 of 110 without it: `ground_check` fails 2 rows (its gen 1 pins), and with the re-pin it reads "GROUND: 0 check(s) failed" |
| Netcode's rollback check | **PASS:** 36 sessions, 86,400 confirmed-tick hash comparisons, 0 failures |
| Netcode's desync check | **PASS:** 162 runs, 252 checkpoints matched, 0 failures |
| the determinism lint and its self-test, the two-fighter ratchet, `validate.js`, the trial switch rows | ok; 117 checks; 365 against 365; 0 errors; 11 rows fit |

## What moves, and which piece moves it

The target moves **18 entries** against `dccd3be8` (`golden-moves-vs-main.txt`). Each piece was recorded alone on the window's base (`records/attribution/`).

| Entry | Full tree (first tick) | brink-act | crater-flatten-rest | brawl-end-cue | medium-perfect 0.35 | L4 260 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `cripple`, `wounds`, `intro`, `rosterHash` | move | | | | (`introComposed`) | **move** |
| `fightHash` | moves | **moves** (the mood's data hash: `toTop` listed) | | | | |
| matches[0], arena seed 1 | 120 | | | | 1,320 | 120 |
| matches[1], planet, swap seed 1 | 120 | 16,800 | 17,040 | | 2,520 | 120 |
| matches[2] to [7], the planet | 120 or 360 | 14,280 to 17,040 (four of them) | | | 120 to 1,560 | 120 or 360 |
| matches[8], arena seed 11 | 120: **ends at 22,856** (was 17,500) | 14,040 | | | 840 (ends 29,390) | 120 (ends 25,602) |
| replays[0] and [1], seeds 11 and 12 | 120 | | | | | **120** |
| the planet match, seed 4 | 480 | | | | 1,320 | 480 |

- **Every entry the full tree moves is moved by some piece alone, and nothing a piece moves alone is unmoved in the full tree.**
- **brawl-end-cue moves nothing,** as Encounter said.
- **crater-flatten-rest moves one match**, from tick 17,040: a crater whose floor was cut.
- **brink-act moves 7 entries:** the mood's data hash, and six matches from their first brink (ticks 14,040 to 17,040). It is the only piece that moves `fightHash`.
- **L4 moves 17 entries from the first wear**, and is the only piece that moves the replays, `cripple`, `wounds`, `intro` and `rosterHash`.
- **Unchanged:** the constants, the rng streams, the tick-0 states, the planet slices and the planet tick-0 states.
- **The arena seed 11 match still ends by KO** (22,856 ticks, under the 12-minute cap), which is what the golden keeps it for.

## Records

- `golden-target.json`, `golden-moves-vs-main.txt`.
- `records/`:
  - the golden logs (cold, warm), `parity.txt`, `render15/` and its log;
  - `world/`: all 110 checks, plus `ground_check_repinned.txt`;
  - `rollback.txt`, `desync.txt`, and the lane logs.
- `records/attribution/`: the table, each piece's moves against the base, its golden log.
- `records/in-window/`: `030/` and `035/` (QA's `WAVE` lines by run), and the two length tables.
- `records/pins/`: `ground_check`'s six values on the full tree, the base and each piece alone.
- `records/scripts/`: the runners, the summaries and the probe, as `.txt`.
