# Power-send run records (Simulation, 2026-12-01)

For `docs/architecture/pending/power-send/`. These runs used a clean export of af3c46a8 (window 2), headless, below normal priority, one job at a time, with a fresh data folder each.

- `check_shipped.txt`: `power_check.gd` as shipped. It fails one row ("no send past what he has (1)"), as CI did on b539c8f0.
- `check_fix.txt`: with `power-send.patch`. 0 failed; the meteor at tier 4 (seed 12345, tick 866) is named apart.
- `check_fix_neg.txt`: with the patch, `--negative-control`. 0 failed. The `FAIL` lines inside it are the blinded switches being caught.
- `run.log`: the runner's summary.
- `scripts/ps_go.sh`: the runner. It still holds the swap step for a variant probe that the EP dropped, so only its check runs ran.
