# Window 10: the hovering start and shallow-band, certified (Simulation, 2026-12-08)

The EP's brief: give a yes or no on World's hovering-start grant (Game Design's ruling C), and certify both goldens on a scratch tree. Determinism and parity must pass on the applied tree. Every run was on scratch copies of main 86d0af0cb, headless, with a fresh data folder each, below normal priority and at most 3 Godot jobs.

## The trees

| Tree | What | Golden (sha256) |
| :-- | :-- | :-- |
| H | main + `w10-hover.patch` 1598a335 + `w10-hover-sim-grant.patch` e1710663 + `w10-hover-tools-grant.patch` 4f08c001 | **6e00c453**19d32c95265146436b750f4355a889b96f741b19c082b57c49d6198c |
| S (the landing tree) | H + `shallow-band.patch` 31b73724 | **ad8cf006**c21b0573608e8da25e6afe4ebbb32a7994b8c583f243d69323b4554c |
| B (attribution) | main + `shallow-band.patch` alone | 04b2a8100645501ec66fcefc8cc45074784ead93a52e83ed73ee3ee90e6aa25d |

All four patches apply cleanly to 86d0af0cb, in that order. Main's golden is 0db715f4.

- `golden-target.json` is S's golden, the one that lands. `golden-target-hover-alone.json` is H's. Each has a `.sha256` beside it.
- Both were made cold, then warm in the same data folder, and gave the same file each time. Both match World's figures.

## What moves

| Against | Moves |
| :-- | :-- |
| H against main | Everything on a planet, from tick 0: the 7 planet matches and the planet match seed 4 (first crater at tick 1,485, was 423; first slide at 519, was 2,333), the planet tick-0 states, `tick0`, `tick0Values`, `cripple`, `intro` and `introComposed`. The two arena matches, both replays and the planet slices don't move. Match lengths are unchanged. |
| B against main | One match, swap seed 1, from checkpoint 104 (tick 12,480): World's README figure. |
| S against H | Two matches, late: mirror-hero seed 1 from tick 16,440 and swap-flip seed 2 from tick 14,880. Shallow-band only acts where a body enters shallow dug water, so on the hover's new fights it changes different matches. |

## Gates

| Gate | H (hover) | S (landing) |
| :-- | :-- | :-- |
| Parity, with the target in place | 89 of 89; golden check passed | 89 of 89; golden check passed |
| Render determinism (CI's way) | passed | passed |
| Node checks (validate, determinism lint and its self-test, both ratchets) | all ok; two-fighter 331 against a baseline of 365 (main 329) | |
| Scripts table (scratch git) | | 350 scripts, ok |
| CI's sim/core lines (39) | 38 clean; `frame_check` fails 5 checks (see below) | with w10-core-pins: 39 of 39 clean |
| `frame_check` with w10-core-pins | 204 checks, 0 failed; negative control 6 of 6 | 204 checks, 0 failed; negative control passes |
| CI's sim/director lines (23) | | 23 of 23 clean |
| Rendering's 15 | | 15 of 15 |
| World's checks (113, `gate.mjs --verdict`) | | 113 of 113, `hover_start_check` among them |
| Netcode's lines with no socket (42: desync, rollback, delay, lan, lan_cards) | | 42 of 42 clean (LAN 1v1's no-entrance start on planet 7, touch 3 is one the hover changes) |

### The one failure: `frame_check`, a stage change

`_bothWays` (Camera's case) opens planet 7, touch 1 with no entrance. With the hover, one fighter starts in the air there:

- "Standing, he stays on his floor" fails by 173 and 350 units.
- The swing takes 105 ticks one way and 55 the other. The swing pivots on the standing fighter and slows by the airborne limit, so this is the law as written.

Main plus shallow-band passes the row unpinned (258 ticks each way). My pin `docs/sim/pending/w10-core-pins/` (4e6080b8) runs the row with `openingHoverDy` 0. It lands with the hover.

## The cost of the hover lookup

The grant reads `openingHover` about three times a tick for each falling fighter. Probe: `records/hover_cost_probe.gd.txt`.

- One call is about 82 µs (planets 7 and 3 medium, about 1,300 field records each).
- A played intro's tick goes from about 21 to 33 µs with the rule off, to about 68 to 77 µs with it on. The worst tick, with both falling, is about 5 calls, about 0.4 ms.
- A fight tick is about 1 ms.

That is within budget, so it doesn't block. If the web intro ever shows in a frame budget, the fix is one memo at setup.

## Records

`records/` holds:
- the lane scripts and logs;
- every check's output (`out/`);
- the moves files;
- the cost probe and its output.

Paths are scrubbed.
