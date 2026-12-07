# Golden window 8: the certified target (Simulation, 2026-12-06)

**For the EP's landing of window 8.**

- **The golden:** `golden-target.json`, sha256 **`12246aeb670fa88059cb18d7937c1833636fc79a7326b11dd18217ab589709d3`** (also in `golden-target.json.sha256`).
  - It goes to `sim/core/test/golden.json`, in place of main's `2d3a2e23…`.
- **Certified:**
  - a cold and a warm data folder give the same file;
  - parity passes against it: exit 0, 89 rows, 0 FAIL.
- **One more park rides window 8:** Simulation's `docs/sim/pending/parity-old-opening/parity-old-opening.patch` (**d1e3f7ca**).
  - Without it, parity fails 3 rows on window 8's tree.
  - The cause is World's clear opening (`touchClear-on`), and none of the three is a sim fault (below).
  - It changes no golden.

## The tree

A scratch git tree of main dcffd79e, one commit per patch, in the EP's order. Every patch applies with `git -c core.autocrlf=false apply`, and every sha1 matches the EP's list.

| # | Piece | Patch | Owner | sha1 |
| ---: | :--- | :--- | :--- | :--- |
| 1 | Medium noHuman | `docs/director/pending/w8-medium-climb/w8-medium-nohuman.patch` | Encounter | 3f4f48a2 |
| 2a | touchClear's schema | `docs/world/pending/opening-distance/grant-schema-touchclear.patch` | World (Tools' file) | 0de8f3ff |
| 2b | touchClear, off | `…/opening-distance/touchClear.patch` | World | 29f7cc6c |
| 2c | touchClear, on | `…/opening-distance/touchClear-on.patch` | World | e961e970 |
| 3 | the bounce cap | `docs/world/pending/bounce-cap/bounce-cap.diff` | World | a8a23233 |
| 4a | the cap reads the stamp | `docs/sim/pending/launch-tier/grant-world-captier.patch` | World (grant) | 353b15ae |
| 4b | the launch tier | `…/launch-tier/launch-tier.patch` | Simulation | 86d7837f |
| 4c | the stamp's line | `…/launch-tier/grant-encounter-launch.patch` | Encounter (grant) | 5d05d4e5 |
| 4d | the CI lines | `…/launch-tier/grant-tools-ci.patch` | Tools (grant) | 3da185c4 |
| 5 | parity's three rows | `docs/sim/pending/parity-old-opening/parity-old-opening.patch` | Simulation | d1e3f7ca |

- **The golden was made on 1 to 4d.** Piece 5 changes only `sim/core/tools/parity.gd`, which `golden.gd` doesn't read, and the final parity ran on 1 to 5.
- **Render-only parks:** the EP's list ride the EP's gate, not this one. They don't move the golden.

## Certification

**How the runs were made:**
- exports of the tree;
- the tree's own `godot-run.sh`, headless, below-normal priority;
- a new data folder per run (the warm golden reuses the cold one's);
- at most three Godot jobs at once.

| Run | Result |
| :--- | :--- |
| the golden, cold then warm (1 to 4d) | **one file**, sha256 `12246aeb…`; 9 matches, 159,645 ticks (main: 166,856) |
| parity through `tools/gate.mjs`, the target in place (1 to 5) | **exit 0, 89 rows, 0 FAIL, the golden check passed**; the long-literal rule passes |
| the same without piece 5 (1 to 4d) | the golden part identical; 3 rows FAIL (`records/parity_without_pin.txt`) |
| Rendering's 15 (1 to 4d) | **15 of 15 exit 0** |
| render determinism, as CI runs it | **determinism passed**: two seeds, 60 Hz, 144 Hz and jitter all the same as the sim alone |
| `launch_tier_check`, and with `--negative-control` | both pass (`gate.mjs --verdict`) |
| World's `power_world_check` and `touch_clear_check` | both pass (`gate.mjs --verdict`) |
| `validate.js`, the determinism lint, the two-fighter ratchet, the fighter-specific ratchet | 0 errors; ok; 364 against 365; 0 (on 1 to 4d, and on 1 to 5) |
| the check-scripts table | ok: 342 scripts, the ratchet at 54 |

**Not run here** (the EP gates the whole list): World's full 110 checks, rollback and desync, and the render-only parks.

## What moves, against main

`golden-moves-vs-main.txt` has the list:
- the tick-0 state and values, `cripple`, `intro`, `introComposed`;
- every match and both replays, from tick 0 (the launch tier's field is in every fighter's hash);
- the planet slices, the planet tick-0 states and the planet match.

**Two matches now end before the time cap:**

| Match | main | noHuman alone | touchClear alone | bounce cap alone | cap + stamp | **window 8** |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| default seed 1 (arena) | 18,000 | 17,406 | 18,000 | 18,000 | 18,000 | **18,000** |
| mirror-villain seed 1 | 18,000 | 18,000 | 18,000 | 18,000 | 18,000 | **17,528** |
| default seed 11 (arena, cap 43,200) | 22,856 | 23,794 | 22,856 | 31,293 | 31,293 | **16,117** |
| the other six | 18,000 | 18,000 | 18,000 | 18,000 | 18,000 | 18,000 |
| **total** | 166,856 | 167,200 | 166,856 | 175,293 | 175,293 | **159,645** |

### Attribution: main plus each piece alone

Records: `records/attribution/`. The stamp needs World's diff under it, so piece 4 was run as 3 + 4a to 4d.

| Piece | Golden sha256 | What it moves |
| :--- | :--- | :--- |
| 1 noHuman | `6061e574…` | `intro`, `introComposed`; all 9 matches from tick 120 to 360. Not the replays or the planet worlds. |
| 2 touchClear (a to c) | `b81bd05c…` | the tick-0 state and values, `cripple`, `intro`, `introComposed`; the 7 planet matches from tick 0; the planet slices, tick-0 states and match. Not the two arena matches or the replays. No match length changes. |
| 3 the bounce cap | `22c6db3c…` | all 9 matches mid-fight (first at ticks 1,200 to 11,160) and both replays (600, 1,320). Not the planet worlds. |
| 3 + 4 (the cap + the stamp) | `39bf51d6…` | Against 3 alone: every hash from tick 0 (the new field), and **one fight: mirror-hero seed 1, from tick 14,880** (27 checkpoints of view and camera, and the light record). Every other match, both replays and the planet match play exactly as with the cap alone. That one fight is the ruling's case: a sender who tiers up in flight. |

`records/attribution/launch_tier_vs_bounce_cap.txt` compares view and camera by checkpoint, leaving the state hash out (`records/scripts/stampfx.py.txt`).

## Parity's three rows (piece 5)

With 1 to 4d, three rows fail:
- `shots`: "a straight bolt moved 0.0 in 10 ticks, not 600.0";
- `a match starts on the floor of a lake or the sea`: "the check reads nothing";
- `the aftermaths`: "a fire line across the seam must mark the same columns…".

**What breaks them** (`records/parity-rows/`, a probe that runs only those three rows):
- They pass on main + noHuman, main + the bounce cap, and main + the cap + the stamp.
- They fail on main + touchClear alone and on the full stack.

**Why each fails:**
- **The bolt row:** it fires at y 3,000 from x 40,000. On the clear opening the ground there is 3,226 (a mountainside); on the old opening it is 702.
- **The lake row:** it needs planet 3's start in a lake, and the clear opening never starts in water.
- **The fire line row:** on the clear opening the line at column 80 runs beside the sea. 12 of its columns are water (depth about 330) where the seam line's are dry, so 95 columns burn against 83. On the old opening both burn 83, the same. It is the world, not the seam.

**The fix, and its proof:**
- **The helper:** piece 5 runs the three rows with `touchClear` 0 and puts the setting back after. It forgets the made planets before and after, because the planet memo is by seed and a gen 2 planet keeps the data it was made with.
- **The first cut didn't forget.** It passed alone but failed `shots` in the full run (`records/parity_pin_first_cut.txt`).
- **A probe with the default world made first reproduces that case** (`p3c_*`):
  - the first cut fails `shots` and the fire line row;
  - this cut passes all three, and the world after them is back on the clear opening.
- Details: `docs/sim/pending/parity-old-opening/README.md`.

## Records

- `records/`:
  - `golden_cold.txt` and `golden_warm.txt`, and `import_cert.txt`;
  - `parity.txt` (1 to 5), `parity_without_pin.txt` (1 to 4d) and `parity_pin_first_cut.txt`;
  - `render15.log` and `render15/`.
- `records/stack-checks/`:
  - render determinism, both runs (the first used `--verdict` by mistake: that script's verdict is "determinism passed", and CI runs it without the flag);
  - `launch_tier_check` and its negative control;
  - `power_world_check` and `touch_clear_check`.
- `records/node/` (1 to 4d) and `records/node-with-pin/` (1 to 5).
- `records/attribution/`: each piece's golden log and its moves against main.
- `records/parity-rows/`: the three-row probes and the fire line and bolt probes.
- `records/scripts/`: the runners, the probes and the lane logs, as `.txt`.
