# Window 9b, the mood window: the certified golden (Simulation, 2026-12-07)

**For the EP's landing of window 9b on main fdc0ed4dc.**

- **The golden:** `golden-target.json`, sha256 **`0db715f4371fa8d44c13d3689129919e4278a5b4110fb70140a946226893bb10`** (also in `golden-target.json.sha256`).
  - It goes to `sim/core/test/golden.json`, in place of main's `8759ed65…`.
- **Certified:**
  - a cold and a warm data folder give the same file;
  - parity passes against it: exit 0, 89 rows, 0 FAIL.
- **It's the same file with or without patches 8 to 13.** The mood parks alone (1 to 7) give `0db715f4…` too, so the six later patches are golden-neutral, as their owners said.
- **Wear is at 250, the rule's start** (Game Design, `docs/design/rulings-2026-12-07.md`, "The window 8 read"). The rule's next step needs QA's read of Medium and Hard. If that read moves the value, I re-cut the one data line and certify the golden again.

## The landing order

All on main fdc0ed4dc with `git -c core.autocrlf=false apply`, in this order. None needed a re-base, and none has CRLF.

| # | Patch | Owner | sha1 | Golden |
| ---: | :--- | :--- | :--- | :--- |
| 1 | `docs/director/pending/in-bed/in-bed.patch` | Encounter | 0f02679e | moves |
| 2 | `docs/design/pending/mood-window-wear/mood-wear.patch` (`wearPerDamage` 250) | Game Design (Simulation's file) | e52fe29f | moves |
| 3 | `docs/world/pending/opening-band/opening-band.patch` (2400 / 3100) | World | 633300c4 | moves |
| 4 | `docs/world/pending/opening-band/opening-band-sizes.patch` | World | f53d51ff | (with 3) |
| 5 | `docs/sim/pending/rush-drop-cap/rush-drop-cap.patch` | Simulation | 314c40cd | moves |
| 6 | `docs/sim/pending/rush-drop-cap/g8b-600.patch` | Simulation | 6b678ed3 | no (check-only) |
| 7 | `docs/sim/pending/rush-drop-cap/grant-tools-ci-600.patch` | Tools (grant) | 5d41ca38 | no (CI name) |
| 8 | `docs/director/pending/gb018-refund/gb018-refund.patch` | Encounter | 3ca8d361 | no |
| 9 | `docs/director/pending/gb018-refund/ai-pace-note.patch` | Encounter | 37a3ba51 | no |
| 10 | `docs/net/pending/lan-2v2-horde-off/lan-2v2-horde-off.patch` | Netcode | 2c858355 | no (switch off) |
| 11 | `docs/net/pending/lan-2v2-horde-off/checks-2v2-horde-off.patch` | Netcode | 42b8f275 | no |
| 12 | `docs/vfx/pending/hash-check-hub/apply.patch` | VFX | 56278c48 | no (tool-only) |
| 13 | `docs/animation/pending/zip-lead-cap/zip-lead-cap.patch` | Animation | 5dd79680 | no (render-only) |
| 14 | `docs/sim/pending/w9b-core-pins/w9b-core-pins.patch` | Simulation, **new** | 6e3d317a | no (check-only) |

Tools' `rushcity-record` rides the window too, as nightly data the EP adds at landing; there's nothing to certify there.

## What moves the golden: each piece alone on main

Records: `records/out/moves_A*.txt` and `viewcam_A*.txt`; the shas are in `records/attribution-goldens.txt`.

| Piece | Golden | What it moves |
| :--- | :--- | :--- |
| in-bed | `5e682ca3…` | default seed 1 (arena) from tick 2,040, and mirror-hero-flip seed 2 from tick 1,800. These are real play changes: view and camera differ at 89 and 136 checkpoints |
| wear 250 | `30e5c48f…` | every match and both replays from tick 120, `wounds`, `cripple`, the intros, `rosterHash`. Two matches end sooner: mirror-villain seed 1 17,528 → 16,903 and default seed 11 16,117 → 15,889 |
| the opening band (3 + 4) | **`b7b7926a…`, World's own figure** | the tick-0 state and values, `cripple`, the intros, the 7 planet matches from tick 0, the planet slices, tick-0 states and match. Mirror-villain seed 1 no longer ends early (17,528 → 18,000) |
| rush-drop-cap | `6b4b6799…` | the planet matches and the planet match. Most only through the new hashed field; play changes in two: default-flip seed 2 (8 checkpoints of view and camera) and the planet match (4) |

**The whole window against main** (`records/out/moves_vs_main.txt`): everything moves.
- The planet matches move from tick 0, the arena matches and replays from tick 120.
- Match lengths: mirror-villain seed 1 17,528 → 18,000; default seed 11 16,117 → 15,889.

## The gates

**How the runs were made:**
- exports of the tree;
- the tree's own `godot-run.sh`, headless, below-normal priority;
- a new data folder per run (the warm golden reuses the cold one's);
- at most three Godot jobs at once.

**Which tree each part ran on:**
- the golden, parity, the core and director lines, and World's first half: patches 1 to 11;
- Rendering's 15 (again), render determinism (again), `hash_check` and Animation's checks: 1 to 13;
- World's second half: 1 to 12 (13 is render-only and no world check reads it).

| Gate | Result |
| :--- | :--- |
| the golden, cold then warm | **one file**, `0db715f4…` |
| parity (`gate.mjs`, the target in place) | **exit 0, 89 rows, 0 FAIL**, the golden check passed |
| render determinism, as CI runs it | **determinism passed**, on 1 to 11 and on 1 to 13 |
| Rendering's 15 | **15 of 15**, on 1 to 11 and on 1 to 13 |
| VFX's `hash_check` (CI's line) | **passed** |
| Animation's `lead_scan --strict` | **passed**: 48,000 fighter-frames, 0 feet first outside a tumble |
| Animation's `anim_check` | **7 failed of 11,595**: the opening band alone fails the same 7 with the same numbers; wear alone passes (below) |
| the horde jump row at 600 (CI's), and its negative control | **both pass**: largest step 376, 0 lodge ticks; the control sees the homing and the jump |
| CI's sim/core lines (39, parity apart) | **37 pass**; `beam_segments_check` and `frame_check` fail on the opening band. With Simulation's `w9b-core-pins` (patch 14) both pass, and so does `frame_check`'s negative control |
| CI's sim/director lines (23) | **20 pass** (`horde_check` 127/0, `horde_lone`, `floorlift`, `match_end` among them); `chase_tap_check`, `beam_trial_check` and `grab_charge_check` fail on the opening band (below) |
| World's checks (112, `world-checks.mjs --list`, each through `gate.mjs --verdict`) | **111 pass**; `ground_check` fails on the wear (below) |
| `validate.js`, the determinism lint and its self-test, the two-fighter ratchet, the fighter-specific ratchet | 351 files, 0 errors; ok (117); ok; 329 against 365; 0 |
| the check-scripts table | ok, in a git copy of the tree (349 scripts, the ratchet at 54); it reads `git ls-files`, so it can't run in an export |

**Not run here:**
- Netcode's lines (`lan_check`, `rollback_check`, desync), and no ENet run locally (the EP's rule);
- the full horde G3 at 600 on the new opening (the CI row passes);
- the look of the new opening.

## What fails, whose it is, and why

Every failure below traces to one piece alone. Records: `records/out/att_*`, `att3_*`, `att4_*`, `ctrl0_*`.

**The opening band (World's patches 3 and 4) alone fails these.** It opens every default-world match at a town's edge, and rows stand on the old opening's ground.
- **Control:** on the final tree with only `planet.json` `touchClear` set back to 0, Encounter's three director checks all pass.

| Check | Rows | Whose | What it needs |
| :--- | ---: | :--- | :--- |
| `beam_segments_check` | 3 | Simulation | **done:** `w9b-core-pins`, patch 14. The pair stands 600 over the ground, and the town's towers stand taller, so the beams meet buildings |
| `frame_check`, aim | 1 | Simulation | **done:** `w9b-core-pins` (`_aimFollow` pinned beside `_swing` and `_poses`) |
| `chase_tap_check` | 3 | Encounter | an old-opening pin: it passes with `touchClear` 0 |
| `beam_trial_check` | 4 | Encounter | the same; the two beam rows fail as `beam_segments_check`'s do |
| `grab_charge_check` | 11 | Encounter (the combat overhaul's brief 1) | the same |
| `anim_check` | 7 | Animation | the band alone gives the same 7 failures, number for number: the horde poses and strikes, per-tick work, a follow-through, a solve carry. A pin or a re-tune, Animation's call |

**The wear (Game Design's 250) alone fails World's `ground_check`.**
- Its six gen 1 hashes are taken after 120 to 180 ticks of a match, and the wear changes damage from the first blows.
- It fails with `touchClear` 0 too, so it isn't the opening.
- This is a re-pin of the six hashes, as World did for window 8.

## Files

- `golden-target.json` and its `.sha256`.
- `records/`:
  - the lane logs (`lane1.log` and `lane2.log` are the first start, stopped when the list grew; `lane1b`, `lane2b`, `lane3` and `lane4` are the runs above);
  - the attribution and control logs;
  - `attribution-goldens.txt`.
- `records/out/`:
  - every run's output;
  - `*_summary.txt` per list (`coreb`, `dirb`, `wc1b`, `wc2`), `r15b_summary.txt` and `r15c_summary.txt`.
- `records/scripts/`: the runners, the lists they read and the helpers, as `.txt`.
