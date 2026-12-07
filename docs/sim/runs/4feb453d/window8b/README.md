# Window 8's golden with b-send-no-catch: certified (Simulation, 2026-12-07)

**Verdict: certified.** The golden is **`8759ed657cda3502ecf2365c3e4ab2fd46459ab2961fc36ef74da374c118f4f4`**.
- It is the file in `docs/director/pending/b-send-no-catch/golden.json`, byte for byte.
- It goes to `sim/core/test/golden.json`, in place of window 8's `12246aeb…`.
- **One entry moves:** the human-input replay (seed 12), from checkpoint 9 (tick 1,080). The B rule moves it: no chase catches a body still on a B send's journey.

## The tree

A copy of the EP's final window 8 tree s481 (scratch tree cedfa8f, base 4feb453d): the full window 8 list with Simulation's `w8-core-pins`, Camera's and VFX's pins, Encounter's `b-send-no-catch` with `full-send-pin`, and that golden. The EP's own s481 wasn't written to.

**How the runs were made:**
- the tree's own `godot-run.sh`, headless, below-normal priority;
- new data folders (the warm golden reuses the cold one's, as the recipe asks);
- at most two Godot jobs.

## Certification

| Run | Result |
| :--- | :--- |
| the golden, cold then warm | **one file**, sha256 `8759ed65…`, **byte for byte Encounter's file** |
| its moves against window 8's 12246aeb (`moves_vs_w8.txt`) | **only `replays[1]` (seed 12) moves**: from checkpoint 9 (tick 1,080), state, view and camera, its light record and final state. All 9 matches, `replays[0]` (seed 11), the intros, the planet slices, the planet tick-0 states and the planet match are unchanged |
| view and camera by checkpoint (`viewcam_vs_w8.txt`) | all 9 matches and the planet match: 0 checkpoints differ, in state, view or camera |
| parity through `tools/gate.mjs`, this golden in place | **exit 0, 89 rows, 0 FAIL** |

## The moved replay is the B rule's case (`probe/`)

The replay was run as the golden runs it (`SimGolden.scriptedReplay(12, 2400, true, [])` on the hand-made arena) on two trees. Their game code differs only in `b-send-no-catch`'s two files, `sim/director/chase.gd` and `chase_tap.gd`:
- **with it:** s481;
- **without it:** a copy of s480b with `w8-core-pins`; every other `sim/`, `net/` and `render/` script outside the tools and tests, and every `data/` JSON file, is the same.

The two runs are the same through tick 1,026. Both have the same chase chain:

| Tick | What happens |
| ---: | :--- |
| 905 | the Rival is launched (an UPPERCUT, earned by a clash won) |
| 961 | the Protagonist chases |
| 982 | the first catch |
| 993 | the second chase |
| 1,006 | that chase's blow is chosen: **B** (`CH_W` 3) |
| 1,010 | the catch: the Rival is sent, launched. With the fix the chaser is marked (`T_KNOCK` 2), and `bJourney` is true from this tick |
| 1,010 to 1,029 | the Rival is still launched: on the B send's journey |
| **1,027** | **without the fix**, a fresh chase starts after the flying Rival ("CHASES after RIVAL's flight (45 ki)") and catches him at 1,042: a third catch on a body B sent. **With the fix** no chase starts; `bJourney` holds |

**Why it moves the golden from checkpoint 9:** tick 1,027 is inside checkpoint 9's span (ticks 961 to 1,080). From there the fight differs: by tick 1,101 the two runs have the fighters in different states.

**Why nothing else moves:** the 9 AI matches never hit this case (Encounter: equal; here: equal at every checkpoint).

## Files

- `cert.log`: the runner's lines.
- `golden_cold.txt`, `golden_warm.txt`: the two golden runs. The file itself is Encounter's (`golden-certified.sha256`).
- `moves_vs_w8.txt`, `viewcam_vs_w8.txt`, `parity.txt`.
- `probe/`:
  - `replay12_without_fix.txt` and `replay12_with_fix.txt`: every tick 600 to 1,101 (the fighters, the director's feed, the chase, launch and catch events);
  - `replay12_b_mark.txt`: the chaser's blow and B mark, ticks 1,005 to 1,030.
- `scripts/`: the runner and the two probes, as `.txt`.
