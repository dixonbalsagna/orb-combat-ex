# split_sweep in reduced mode: triage (2026-12-01, main 56dd1865)

Reduce flashing forced on in a scratch copy: the `flash_reduced` defaults in split_rig.gd and split_view.gd set to true, as the camera's own checks read it. Every run headless through tools/godot-run.sh with fresh data.

| File | Run | Result |
| :--- | :--- | :--- |
| `reduced-full-budget-on-57ff62df.txt` | full sweep, reduced, the sweep's default (travel budget ON), on 57ff62df | FAILED 25 |
| `reduced-stage-chain-budget-on.txt` | `--only=stage chain`, reduced, budget on | stage chain 2/3/5 off his pane 23 to 34 ticks; opening default 0.055 from the edge |
| `reduced-stage-chain-budget-off.txt` | the same, `--budget=off` (as shipped) | passed: 0 ticks off; opening default 0.129 |
| `reduced-full-budget-off.txt` | full sweep, reduced, `--budget=off` | FAILED 14: beam struggle push (by design: halved), transformation full and low angle (by design: calm break, 35d15458), fold, real match 17 full |
| `normal-full-budget-off.txt` | full sweep, normal, `--budget=off` | FAILED 2: fold, real match 17 full |

## Findings
- **Stage chain and opening default are not real.** The sweep runs the travel budget, which ships off, and under Reduce flashing its limit is TRAVEL_MAX_REDUCED 0.03. If the budget is ever switched on, both come back.
- **The transformation rows are by design.** The calm break (no hard cut under Reduce flashing) has no wide sky hole; the fighter keeps his own.
- **fold and real match 17 full fail with the budget off in both modes.** That is what ships, and the gate's default hides it. Fix: docs/camera/pending/anchor-whip/.
