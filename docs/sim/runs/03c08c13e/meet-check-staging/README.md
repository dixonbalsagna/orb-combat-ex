# meet_check: the two rows as they were run (test only)

22 December 2026, Simulation. Fixes the two rows CI failed after 2477e4bf0. **One file: `sim/core/tools/meet_check.gd`. No game code.**

**Cause.** GB-034's patch was cut at 03:04. Both rows were edited at 03:10 and the edited check was run at 03:15, but the patch was never cut again. So the "0 failed" reported was for a tree, not for the patch. All 8 files in the landed patch equal 2477e4bf0 byte for byte, and the game code run was the landed game code.

**The rows**
- **Down to its foot.** Measured against the house's own foot and the ground under him, not by a length of drop. On both settings he meets 85 over the foot and lies 10.3 under it, on the ground, which is lower beside the house.
- **Two meetings.** The landed row's first hit went THROUGH: the house fell, nothing was held, and the second event was the next house, 259 further on (`docs/sim/runs/03c08c13e/meet-check-staging/landed_row_probe.txt`). The row now gives the wall 100 to spare (`taken = -100`, tests only) and sends him at 600, so he stops. It also asks that the wall lets him go when he is away, and that the second meeting is that same wall.

**Run from the patch in a clean clone of 03c08c13e**

| Run | Last line |
|---|---|
| main's setting | `MEET CHECK: 0 failed` |
| Orb's state (`tools/orb-state.mjs`) | `MEET CHECK: 0 failed` |
| negative control | `meet_check negative control PASS: unbreakable buildings made 8 checks fail, the blinded walls-off rows 4` |

Patch sha256 `6ebcc6250d475b7b5ac62eb533e44fe9f5127372a1560a29b7a1462d248c09b0`. It also passed `git apply --check` on 9d958bc67. Logs are beside the probe.

**Apply:** `git apply docs/sim/pending/meet-check-staging/meet-check-staging.patch`
