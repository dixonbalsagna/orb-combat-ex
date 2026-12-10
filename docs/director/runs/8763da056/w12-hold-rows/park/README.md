# w12-hold-rows: two more hold-to-go rows (Game Design's decisions 5 and 6)

Encounter, 2026-12-09. Checks only, against main 8763da056: `sim/director/tools/horde_check.gd` +68 / −0. No sim code or data changes, so the golden is untouched. Game Design confirmed decisions 5 and 6 in 8763da056 (`docs/design/rulings-2026-12-09.md`) and asked for these two rows.

| File | Owner | What |
| :--- | :--- | :--- |
| `w12-hold-rows.patch` (sha1 acef6ebf) | Encounter | two T16 functions, `_t16pass` and `_t16faced`, and their two calls in `_t16` |

Apply with `git -c core.autocrlf=false apply`. It applied unchanged on 8763da056 and rebuilds the tested file byte for byte.

## The rows (hold to go on, on a staged scene)

- **Row 5, decision 5** (`_t16pass`). An enemy on you is checked only as the flight starts:
  - A flight at a target 29 bh off passes 1.5 bh from a body that doesn't swing (6 bh along, 1.5 bh up). It is within `tradeBh` of the body for 3 ticks.
  - It flies on, still after its target, to the lunge at it (`stop arrived`, and the blow starts at the target).
  - Control: let go beside that body and press X there. The body is hit, said `press` (`keys|1|0`).
- **Row 6, decision 6** (`_t16faced`). With nobody as the target, the nearest body is 20 bh in front, so the press turns the fighter to face it; another body is 24 bh behind.
  - The faced one falls at tick 5 of the count, by the check's stand-in for a blow.
  - After 10 ticks the hold takes the one behind, said `hold` (`keys|0|0`), and flies at it.
  - Let go at tick 12, the player has moved 29.2 units, under half a body height (37.5).
  - Comparison: with no fall, the hold takes the faced one in front.

## The gate

`horde_check` on 8763da056 with the patch, through the launcher, headless, below normal priority: **224 checks, 0 failed, in 519 s**.
- T16 now has 45 rows: the 41 landed and these 4.
- The other 220 rows are word for word the landed record (`docs/director/runs/b16fc0a3e/w12-hold-to-go/horde/horde.txt`).
- The run ended at 23:29 Pacific.

Records: `docs/director/runs/8763da056/w12-hold-rows/`.
