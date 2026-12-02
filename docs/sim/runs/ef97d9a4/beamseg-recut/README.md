# beamseg-trial's re-cut: the records (Simulation, 2026-12-02)

The re-cut is `docs/architecture/pending/beamseg-trial/beamseg-trial.patch`, e8dcd250. Its README has the change and the table of results.

- `checks/`: each run's log.
  - **The `_p9r` files are the tree `p9s`:** W4's eight pieces + the re-cut + Encounter's `beam-trial-row` a33db081. The labels kept an earlier name.
  - `ls_p9`: `load_split` on W4 + the first cut (fa395712), failing.
  - `bt_first_cut.txt` and `bt_w4_alone.txt`: `beam_trial_check --ci` with the first cut (1 failed) and on W4 alone (0 failed).
  - `_mainr` is main ef97d9a4 + the re-cut.
  - `gold_w4br` is the EP's tree s472 with the first cut swapped for the re-cut, against window 4b's golden.
- `probe/`: M1's three let-go beams in a brawl, each run to 240 ticks with no stop at the outcome, with the stream (`stream_on.txt`) and without it (`stream_off.txt`).
- `scripts/`: the runner, the edit, the probe's maker and the seed-11 probe.
