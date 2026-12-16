# Measured CI job times after the rebalance (Tools, 2026-12-15)

Parked. Made on 921d1ac96. `measured.patch`: time notes only, in `ci.yml` and `tools/ci-budgets.json`. No job, step or limit changes.

Run 49724459585 (04f1a20bf, green), minutes:

| Job | Expected | Measured | Budget |
| :--- | :--- | :--- | :--- |
| `orb-state` | 15.9 to 21.5 | 17.5 | 30 |
| `orb-state-b` | 18.4 to 21.7 | 28.1 | 30 |
| `orb-state-c` | 13.0 to 19.1 | 14.4 | 30 |
| `orb-state-d` | 17.6 to 25.5 | 25.8 | 30 |
| `orb-state-e` | about 18 at most | 12.7 | 20 |
| `orb-state-f` | 20.2 to 25.4 | 20.0 | 30 |
| `orb-state-anim` | 10.1 to 21.9 | 10.1 | 20 |
| `godot-sim` | up to about 28 | 18.9 | 30 |

`swing_legal_check` took 161 s in `orb-state-c` and 164 s in `godot-director` on that run. On 5d9e362a6 it ran over its 300 s limit and failed `orb-state-c` (run 49714549901, first attempt).

The next run (49735315010) was still queued, so this is one run for the changed jobs. The unchanged ones quote seven.

**Margins.**

- `orb-state-d`: a slow runner can pass the budget. Grab and charges and the HUD check took 1345 and 656 s on 49714549901, about 34 minutes as the job now stands (the job then also ran render determinism and took 44 of its 45 minute limit).
- `orb-state-b`: 28.1, the highest of seven runs; `fall_flight` 713 s against 362 to 584 before. One run does not say whether the runner or the check is slower.

**Checked.** `check-workflows`, `check-workflow-shell`, `ci-budgets-check` and its self-test, and the content screen pass. No CRLF.
