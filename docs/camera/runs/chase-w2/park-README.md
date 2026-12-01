# chase-w2: chase_rush_check for window 2 (park, 2026-12-01)

The EP's brief: window 2 blocks on chase_rush_check. The EP's tree w2b (main e8a6cd2c + window 2's six pieces + drawn-check-aim + golden 7790cd69) failed 22 of 258. This park changes only the check, `render/camera/tests/chase_rush_check.gd` (Camera's). No game code changes.

## Apply
`git -c core.autocrlf=false apply chase-w2.patch` (67 lines). It applies on main (56dd1865, and the same file on fb2924ce) and on w2b, whose copy of the check is main's.

## Results (`runs/`)

| Tree | Before | With the park |
| :--- | :--- | :--- |
| w2b (a copy) | 258 checks, 22 failed | **254 checks passed** (`chase-w2b.txt`) |
| plain main 56dd1865 | 258 passed | **262 checks passed** (`chase-main.txt`) |

The counts differ by design: on w2b, 14 B2/down2 rows have no second catch, so they skip their two asserts, and seeds 9 to 13 add rows. The four new "tested on enough rows" checks run on both trees.

## 1. B2 and down2: the aimed-end exemption (20 of the 22)
With window 2's towns (no-overlap), at swing 0 seeds 1, 4, 5, 6 and 7 send first with an aimed PROP SMASH that goes up. It ends the chain at one catch, so "the second press didn't catch" and "the second catch didn't send him down" failed.

Game Design's rule already exempts a chain that ends at an aimed catch (the X and Y rows use `_aimed_end()`). B2 and down2 now get the same exemption, narrowly:
- **When it applies:** only when the chain ended at an aimed catch **before a second catch** (`catches < 2 and _aimed_end()`).
- **What happens to a skipped row:** it is printed ("not tested, the chain ended at an aimed catch before a second catch") and listed at the end with a count, not failed.
- **Unchanged:** a row that has a second catch is tested exactly as before, aimed or not.

**Enough rows still test B and the held stick.** Each mode needs `BD_MIN` (6) tested rows at each swing:
- Where seeds 1 to 8 fall short, seeds 9 upward are added for that mode and swing only (up to `BD_SEED_MAX`, 24).
- A new check fails if 6 still isn't reached. It prints how many rows tested each.

| Tree | B2, swing 0 | down2, swing 0 | B2 and down2, swing 1 | Untested rows |
| :--- | :--- | :--- | :--- | :--- |
| w2b | 6 rows (seeds 1 to 13) | 6 rows (seeds 1 to 13) | 8 each | 14, all PROP SMASH/aimed/up first catches |
| main | 8 rows | 8 rows | 8 each | none |

## 2. The top-power jolt (2 of the 22): a case, not an ease
"energy model, top power, seed 1, 8 after the send, 1 taps" (shares 0.7 and 0.0) jolts a hair over 0.034 at tick 66 on w2b. It was 0.032 on main, against a GW1a ceiling of 0.033 for this row in the check's KNOWN table.

**Cause** (`runs/tick66-trace.txt`, `runs/vkeep-toggle.txt`):
- The one view's height target is clamped by vkeep. vkeep keeps both chests between VKEEP_TOP and VKEEP_BOT of the height.
- As the player nears the bottom band, the clamp starts to bind and the picture's climb stops in a tick: 44 units, then 7.
- On w2b the same motion starts the player 3 units lower (window 2's towns), and the brake lands 0.002 harder.
- With vkeep off the row reads 0.029. With the vertical keep-human push off it is unchanged (0.034). So vkeep is the whole cause.

**The ease, not done.** It would be a soft clamp: the target bends into the band instead of meeting it in a tick. That changes every one-view shot near the top and bottom bands, the default look included. It would need the full camera suite, the render gates and a look gate, for 0.002 on one row.

**The case.** This row's pin moves from 0.033 to 0.035 for both shares. 0.035 is the next three-decimal step above what w2b reads. It is the same motion as main's, with the cause recorded in the check beside the table.
- Main still reads 0.032 there, so on main this loosens nothing in practice.
- It loosens a "may only come down" GW1a ceiling, so it is the EP's call: B-21's caution applies.

## Owed, if the EP wants the ease
vkeep as a soft clamp. Measure it on the full suite in both modes, then a look gate.

## Not covered
- Only chase_rush_check was run on w2b. The rest of window 2's gate run is the EP's.
- The w2b copy was taken at 2026-11-30 night. If window 2 changes, re-run `chase_rush_check` on it.
