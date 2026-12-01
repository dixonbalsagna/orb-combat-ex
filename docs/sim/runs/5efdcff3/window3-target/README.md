# Golden window 3: the certified target (Simulation, 2026-12-01)

**For the EP's gate of window 3.** The golden that main 5efdcff3 plus the window's six pieces records. It's certified: the same file from a cold and a warm data folder, and parity passes against it.

`golden-target.json`, sha256 `2c1c2c7d86b58fd3f088cfd007332e4a338821b165733ce6f5a08d92389e1fca`. It goes to `sim/core/test/golden.json`.

## The tree

A clean export of main 5efdcff3, then these, strictly (`git -c core.autocrlf=false -c core.eol=lf apply`), in this order. Each also applies on its own on 5efdcff3.

| # | Patch | Owner | sha1 |
| ---: | :--- | :--- | :--- |
| 1 | `docs/director/pending/lure-brink/lure-brink.diff` | Encounter | `eebb00cc4c91…` |
| 2 | `docs/director/pending/brink-hunt/brink-hunt.patch` | Encounter | `1088170afb9c…` |
| 3 | `docs/director/pending/brink-hunt/grant-tools-schema.patch` | Tools | `7153d3417949…` |
| 4 | `docs/director/pending/blur-loop/blur-loop.patch` | Encounter | `39fb1a68f7fa…` |
| 5 | `docs/architecture/pending/length-l4/length-l4-275.patch` | Simulation | `34fce0463826…` |
| 6 | `docs/world/pending/pad-trim/pad-trim.diff` | World | `6d85db8a08c6…` |

The EP's tree also adds one CI line for `blur_loop_check`; it doesn't touch the sim.

## Certification

Every run went through the tree's `tools/godot-run.sh`, below normal priority, one Godot job at a time, with a fresh data folder each (the warm run reuses the cold run's).

| Run | Result |
| :--- | :--- |
| the golden on plain 5efdcff3 | main's golden to the byte, `7790cd69…`, so the moves below read against a sound base |
| the golden from a fresh data folder (cold), then again in the same folder (warm) | **one file**, sha256 `2c1c2c7d…`; 9 matches, 171,758 ticks |
| parity through `tools/gate.mjs`, against it | **exit 0, 89 rows, 0 FAIL, golden check passed** |
| Rendering's 15 | **15 of 15 pass** (window 2's `after_check` fault has been fixed since) |

## What moves, and which piece moves it

The full tree moves 17 entries against main's golden (`golden-moves-vs-main.txt`). To say which piece moves which entry, I recorded the golden on 5efdcff3 with each piece alone (brink-hunt with its Tools grant). Records are in `records/partial/`.

| Piece alone | Its golden (sha256) | What it moves |
| :--- | :--- | :--- |
| lure-brink | `0d0a67d7…` | **only `matches[8]`**, default seed 11 on the arena, from tick 33,000. It ends sooner: 42,499 ticks to 38,310 |
| brink-hunt + Tools' schema grant | `d9d47b59…` | **only `matches[8]`**, from tick 32,880 (state lane). It ends at 36,541 |
| blur-loop | `df740964…` | **only `replays[1]`**, seed 12, from tick 2,280 |
| L4, 275 | `c5bcadde…` | **all 17**: `cripple`, `intro`, `introComposed`, `wounds`, `rosterHash`, every match (from tick 120, or 240 for mirror-hero s1), both replays (from 120), and the planet match (from 480). `matches[8]` ends at 26,982. This is the same file as the L4 golden on window 2's tree, as it should be, since main's golden is still window 2's |
| pad-trim | `41a2500c…` | **five entries, mostly in the view lane**: swap s1 (from 2,880), mirror-villain s1 (from 10,200; the only one whose state and final also move), mirror-villain-flip s2 (from 16,080), mirror-hero-flip s2 (its light digest only), and the planet match (from 360, view lane) |

**Every entry the full tree moves belongs to one of the six.** The full tree moves exactly L4's 17 entries; the others' moves are all inside that set. Nothing moves that no piece moves on its own.

**Unchanged on every tree:** the constants, rng streams, wrap, sin and cos, pow, the six tick-0 states and values, `rally`, `mood`, `fightHash`, `keyed`, planet slices and planet tick-0 states.

### In the full tree

- **The planet match's first move is pad-trim's:** tick 360, view lane. L4's comes at 480 (state). Its firsts don't move: crater 445, slide 547.
- **`matches[8]` (seed 11) ends at 27,758 ticks**, by KO. L4 alone ends it at 26,982; lure-brink and brink-hunt alone at 38,310 and 36,541.

### Two notes against the expected list

1. **pad-trim moves "matches", not "replays".** World's README calls its three moved rows "replays". They are three of the planet matches (swap s1, mirror-villain s1, mirror-villain-flip s2), at the ticks World gives. No replay moves with pad-trim.
2. **pad-trim also moves a fourth match, in its light digest only:** mirror-hero-flip s2. None of its 151 checkpoints and not its final hash differ, so World's tick-by-tick list wouldn't show it. It isn't a fault, just one more row for World's list.

## Records

- `records/`:
  - the golden logs: `golden_cold.txt`, `golden_warm.txt`, and `golden_base_5efdcff3.txt` for plain main;
  - `parity.txt`;
  - the run log;
  - the run scripts (`w3_go.sh.txt`, `rgates2.sh.txt`).
- `records/render15/`: Rendering's 15 on the full tree.
- `records/partial/`: each one-piece tree's golden log and its moves against main.
