# Golden window 5: the certified target for the EP's tree w5a (Simulation, 2026-12-03)

**For the EP's gate and landing of window 5.** This is the golden that the EP's tree w5a records, as built. It's certified: the same file from a cold and a warm data folder, and parity passes against it.

`golden-target.json`, sha256 `dccd3be88df3ac35c9da93d5d14cc8e18d1a64c2cadcc079e492548b676a7bb1`. It goes to `sim/core/test/golden.json`, in place of window 4b's `82e639d8…` (`docs/sim/runs/ef97d9a4/window4b-target/`).

## The tree

w5a, commit 8b2719c, from a fresh export into my scratch (the EP's folder was only read). It is:
- **The base:** the EP's s475 tree (285ae6f): main dc7f4253, then the s475 stack (easy-nohuman, medium-close, wind-rest-in-exchange, snap-escape-chase, brawl-enders, spark-y-derive with its spark-up grant, the LAN chain and the rest of `s475-list.txt`).
- **Then window 5, in this order:**

| # | Patch | Owner | sha1 |
| ---: | :--- | :--- | :--- |
| 1 | `docs/director/pending/arrival-clamp/arrival-clamp.patch` | Encounter | `7de2ebe2…` |
| 2 | `docs/director/pending/zip-chain-refund/zip-chain-refund.patch` | Encounter | `d61c89cd…` |
| 3 | `docs/director/pending/zip-straight-ticks/zip-straight-ticks.patch` | Encounter | `fe9664de…` |
| 4 | `docs/director/pending/brawl-exit/grant-tools-brawl-exit.patch` | Tools (grant) | `bfb4ee92…` |
| 5 | `docs/director/pending/brawl-exit/brawl-exit.patch` | Encounter | `96d26e49…` |
| 6 | `docs/world/pending/crater-flatten-on/crater-flatten-data.diff` (flatten on, shape A) | World | `8ccb2ffa…` |
| 7 | `docs/world/pending/crater-flatten-on/ground-check-w5.diff` | World | `e32de5c8…` |

- **Proof it's that and nothing else:** an export of s475 with these seven applied in this order (`git -c core.autocrlf=false -c core.eol=lf apply`) is byte for byte the export of w5a (`diff -r`: no difference).
- Every piece also applies alone on s475.
- Dropped from window 5 and not in the tree: the act clock and the brink act.

## Certification

Every Godot run went through the tree's `tools/godot-run.sh`, headless, at below-normal priority, one job at a time, each with a new data folder. The warm run reuses the cold run's folder.

| Run | Result |
| :--- | :--- |
| the golden on w5a, cold, then warm in the same folder | **one file**, sha256 `dccd3be8…`; 9 matches, 161,500 ticks (window 4b: 171,780) |
| the golden on s475 alone | **window 4b's `82e639d8…` to the byte**: the s475 stack is golden-neutral, as its owners said |
| parity through `tools/gate.mjs`, against the target | **exit 0, 89 rows, 0 FAIL, golden check passed** |
| the determinism lint, and its self-test | **ok** (no engine trig, PI/TAU, random numbers or clock in the sim); self-test ok, 117 checks |
| web parity's self-test | **ok**, 12 checks |
| web parity in full (native and web against the target) | **passed:** 45 golden keys identical to the target natively and on the web (headless Chrome through Tools' launcher), 8 extras identical native and web; the engine 4.7.2-stable everywhere |
| Rendering's 15 | **14 of 15 pass.** `after_check` fails one row with brawl-exit in. It's the check's yardstick, not a fault in the picture: see below |

## What moves, and which piece moves it

The target moves 17 entries against `82e639d8` (`golden-moves-vs-main.txt`). To find which piece moves which, I recorded the golden with each piece alone on s475 (`records/partial/`; the table is `records/attribution.txt`). World's ground-check re-pin is a check file that the golden doesn't read, so it isn't run alone.

| Entry | Full tree (first tick) | arrival-clamp | zip-chain-refund | zip-straight-ticks | brawl-exit + grant | crater-flatten-data |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `tick0`, `tick0Values`, `cripple` | moves | | | | | **moves** |
| `intro`, `introComposed` | moves | moves | | moves | moves | moves |
| matches[0], default s1, the arena | 120 | 120 | 17,400 | 120 | 480 | |
| matches[1] to [7], the seven planet matches | 0 | 120 | from 600 to 14,520 | 120 or 240 | 240 to 480 | 0 |
| matches[8], default s11, the arena | 120 | 120 | 27,720 | 120 | 840 | |
| replays[0], seed 11 | 120 | 120 | | 120 | 120 | |
| replays[1], seed 12 | 720 | **720** | | | | |
| the planet match, seed 4 | 0 | 120 | | 600 | 1,080 | 0 |

- **Every entry the full tree moves is moved by one of the pieces on its own, and nothing a piece moves on its own is missing from the full tree.**
- **Owned by one piece alone:**
  - `tick0`, `tick0Values` and `cripple` are crater-flatten-data's. A default match starts with two small craters in the store, and the switch levels their floors too (World's README: the first difference is one height, by 0.014).
  - replays[1] is arrival-clamp's.
  - Every other entry has two or more owners.
- **The owners' own notes agree:**
  - zip-chain-refund moves exactly the nine matches from the ticks in Encounter's README (17,400, 1,320, 14,520, 2,280, the four seed-2 flips at 600, and 27,720), and nothing else.
  - arrival-clamp moves the intros and all nine matches from tick 120, as its README says.
  - crater-flatten-data moves from tick 0 on the planet matches and none on the arena, as World said.
- **Unchanged:**
  - constants, the rng streams, wrap, sin and cos, pow, exp and log;
  - `rally`, `mood`, `fightHash`, `wounds`, `rosterHash` and `keyed`;
  - the planet slices and the planet tick-0 states.

### In the full tree

- **Seed 11 on the arena ends by KO at 17,500 ticks** (KO + 3 s), against 29,223. Each piece alone gives a different length (arrival-clamp 34,109, zip-straight-ticks 37,899, brawl-exit 20,862, zip-chain-refund the same 29,223), so the pieces play out together differently in this one match. **The golden still holds its KO under the 12-minute cap**, which is what the recipe keeps it for. It's one seed, not a read of match length.
- **Mirror-villain s1 now runs to the 18,000-tick cap** (window 4b: KO at 16,557). Every piece alone does the same.
- **The planet match still has both of its firsts:** the crater at tick 445, as before, and the slide at 560 (was 547). arrival-clamp alone loses the crater, but the full tree keeps it, so seed 4 doesn't need re-picking.

## Rendering's after_check: one row, a yardstick

`after_check`'s row "one within 24 units of its fighter is not drawn and takes no place: the five off him are all drawn" fails on w5a. Records are in `records/after/`.

**Which piece:**
- It passes on s475, and with arrival-clamp, zip-chain-refund, zip-straight-ticks or crater-flatten-data alone.
- It fails with brawl-exit alone and in the full tree.

**Why it's the check and not the picture:**
- The row builds a fake scene of six after-images around fighter 0 after its own matches (seed 10, tick 900). Five of them are well off him, and one is 12 units from **his place in the sim**.
- The renderer decides whose after-image a particle is from **where the fighter is drawn**, and the check draws at alpha 0, the tick before.
- On s475 the two places are 7 units apart in x and 6 in y, so the near one stays 19.9 from him and is skipped, as the row expects.
- With brawl-exit, his tick 900 is a fast flight. The drawn place is 18.8 units off in x and 41.6 in y, so the near one is 51.8 units from him: a sixth after-image, and the oldest is skipped.
- The rule the row tests (an after-image on its fighter takes no place) still holds in the picture.

**The smallest fix (Rendering's file, `render/tools/after_check.gd`):**
- **What it changes:** the row places its six after-images off the fighter's drawn place, `host.fighter_x(0, host.alpha())` and `host.fighter_pose(0, host.alpha()).y`, instead of `f.x` and `f.y`.
- **The patch:** `records/after/proposal/after-drawn-place.patch`, sha1 `b097d6aa`, 2 lines changed and 3 added.
- **What it does:**
  - passes on s475, so on main too, and on the full tree;
  - with the clear distance's skip taken out of `particle_view.gd`, a negative control, it fails the row as it should;
  - it touches no golden.
- **It's a proposal for Rendering**, not a park of mine.

## Web parity

`node sim/core/tools/web_parity.mjs` on w5a with the target in place, under the launcher's `--print-env` (a new data folder) and the browser through Tools' launcher (`records/web-parity/`).

| Step | Time |
| :--- | ---: |
| import | 22 s |
| the probe, native | 326 s |
| the web export | 17 s |
| the web run, 53 keys | 390 s |

**It passed:** 45 golden keys identical to `golden.json` natively and on the web, and 8 extras identical native and web.

**The first try failed at the web export**, and the cause is Tools' (`first-try_*`):
- The run's data folder had no web templates.
- Every file in the installed templates folder already has **1,024 hard links**, NTFS's limit: each new run data folder links them, and the links are never removed.
- So the launcher's `ln` fails everywhere now, and `--print-env` only links (an export through `godot-run.sh` itself copies).
- The second try copied only `version.txt` and the eight `web_*.zip` (about 90 MB) into the new data folder first (`records/scripts/w5_wp2.sh.txt`).

## Re-checking on a changed tree

If s475's gate changes the tree, the target is re-checked, not re-recorded:
- one golden run on the new tree, compared with `golden-target.json` to the byte;
- then parity through `gate.mjs`.

It's re-recorded only if that fails, with the same piece-alone attribution.

## Records

- `golden-target.json`: the certified golden.
- `golden-moves-vs-main.txt`: its moves against `82e639d8`.
- `records/`:
  - the golden logs: cold, warm, and s475 alone, with their moves;
  - `parity.txt`;
  - the determinism lint and its self-test;
  - web parity's self-test;
  - `web-parity/`: the full run, and the first try's export log;
  - `attribution.txt`;
  - `run.log`.
- `records/partial/`: each piece's golden log and its moves against s475: A arrival-clamp, R zip-chain-refund, S zip-straight-ticks, B brawl-exit + grant, C crater-flatten-data.
- `records/render15/`: Rendering's 15 on w5a.
- `records/after/`:
  - after_check at the base, each piece and the full tree;
  - the probe of the row (`*_after_probe.txt`);
  - `proposal/`: the fix, its runs and the negative control.
- `records/scripts/`: the runners and tools, as `.txt`.
