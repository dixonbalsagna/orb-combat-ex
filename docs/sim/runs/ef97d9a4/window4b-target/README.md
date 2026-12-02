# Golden window 4b: the certified target for the EP's combined tree s472 (Simulation, 2026-12-02)

**For the EP's landing of window 4.** This is the golden that the EP's combined tree s472 records, as built. It's certified: the same file from a cold and a warm data folder, and parity passes against it.

`golden-target.json`, sha256 `82e639d8216c25e87892f64b4a269aa4ef9cdc1429225e895947468a259135d7`. It goes to `sim/core/test/golden.json`, in place of window 4's `2e7956b0…` (`docs/sim/runs/de06fef5/window4-target/`).

## The tree

The tree is s472, the EP's combined gate tree. It's a fresh export of its one commit (86ea6d3), built by the EP's `s472-build.sh`:
- **The base:** main ef97d9a4. Nothing under `sim/`, `data/`, `render/` or `tools/` has changed on main since.
- **Then, strictly in order:** window 4's eight pieces, `beamseg-trial` (fa395712), and the 39 parks after it (brink-close A, B and C among them, then the well's three and spell-fade).
- **Its golden as built** was window 4's, `2e7956b0`.

## Why it moves: brink-close C

The EP's gate failed its golden stage on seed 11: "first full-state difference by tick 26880 (checkpoint 224)". I bisected it on the tree, park by park.
- **How:** the export, then each park reversed in turn, so each prefix is the EP's own build to that point. At each prefix I ran only the golden's seed-11 match, against `2e7956b0` (`bisect/`).

| Prefix (after park n) | Seed 11 |
| :--- | :--- |
| 9 (W4's eight + beamseg-trial) | identical: 29,406 ticks, all 246 checkpoints |
| 12, 13, 14 (through brink-close B) | identical |
| 15 (brink-close C) | moves at checkpoint 224 (tick 26,880), state only; ends at 29,223 |
| 18, 21, 33, 45, 48 | the same move |
| 15 with C's `close` values at 0 | identical |

- **What C adds:** `brinkHunt.close` in `data/director/ai.json` (Easy 0.10, Medium 0.25, Hard 0), and brawl.gd's `_huntClose`. With its rival on the brink, a keyed draw at that share decides whether the computer's brawl string ends with the launcher. It's Game Design's ruling (`wave1-balance-read.md` section 7 item 4), with no switch: a real, intended change.
- **Why parity passed on main:** there, seed 11 ends by KO at 27,758, before any string starts with a rival on the brink. In window 4 the match runs to 29,406, and the first such string comes before tick 26,880.
- **The EP's call:** window 4 lands with brink-close in, so the golden is re-certified on the full tree.

## Certification

Every run went through the tree's `tools/godot-run.sh`, at below-normal priority, one Godot job at a time, with a fresh data folder each. The warm run reuses the cold run's folder.

| Run | Result |
| :--- | :--- |
| the golden, cold, then warm in the same folder | **one file**, sha256 `82e639d8…`; 9 matches, 171,780 ticks |
| its moves against `2e7956b0` (`golden-moves-vs-w4.txt`) | **one entry:** `matches[8]`, default seed 11 on the arena. It moves from checkpoint 224 (tick 26,880, the state only) and ends at 29,223 ticks against 29,406. Nothing else moves |
| the full tree with C's `close` values at 0 (Easy and Medium) | **`2e7956b0` to the byte.** Every move is brink-close C's draw, and the other 38 parks after window 4 are golden-neutral on it too |
| parity through `tools/gate.mjs`, against it | **exit 0, 89 rows, 0 FAIL, golden check passed** |
| Rendering's 15 | **15 of 15 pass**, 0 FAIL lines |

## Records

- `golden-target.json`: the certified golden.
- `golden-moves-vs-w4.txt`: its moves against `2e7956b0`.
- `records/`:
  - `golden_t.txt`, `golden_t_warm.txt` and `golden_z.txt`, the golden logs;
  - `moves_z.txt`;
  - `parity.txt`;
  - `run.log`;
  - the run scripts (`w4b_go.sh.txt`, `rgates2.sh.txt`).
- `records/render15/`: Rendering's 15 on the tree.
- `bisect/`: the seed-11 probe, the runner and its logs, and the prefix list.
