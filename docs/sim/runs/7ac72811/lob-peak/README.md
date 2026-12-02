# Records: the lob over the roofs (Simulation, 2026-12-02)

The park is `docs/sim/pending/lob-peak/`.
- **The tree:** an export of the EP's combined tree s472 as built, with beamseg-trial's re-cut swapped in, `lob-buildings` (8e26ff73) applied, and the park.
- **How the runs were made:** through `tools/godot-run.sh` (gated by `tools/gate.mjs`), headless, at below-normal priority, one Godot job at a time, each with a fresh data folder.

## gates/

| File | What |
| :--- | :--- |
| `lint.txt`, `validate.txt` | the determinism lint (ok); the data validator with Tools' grant (0 errors) |
| `load_split.txt` | ok |
| `ballistic.txt` | `ballistic_check`, 58 of 58, with the new rows and their reported lines |
| `parity.txt` | 89 ok, 0 FAIL, the golden check passed against window 4b's 82e639d8 (the switch off) |
| `rollback.txt`, `desync.txt` | Netcode's trial rows as CI runs them: PASS and PASS |
| `rows_alone.txt` | the lob rows alone (a trimmed copy of the check, `lp_fast.py`), before the tower sites counted endings on any tower |
| `run.log` | the runner's lines |

The runner's "script errors 1" counts the gate's own "no SCRIPT ERROR lines" line. There were none.

## probe/

| File | What |
| :--- | :--- |
| `planet7_tower_line.txt` | planet 7's buildings on s472 by kind against 750 units: all 2,581 houses at or under; 42 of 842 towers at or under 750.5; the three heights near the line (a house at 750.0, towers at 748.4 and 751.4) |
| `as_ruled_sites.txt` | the 13 ground sites with nothing over the old 8 bh line between, from the build as first ruled (A): each site's geometry and the reported lines. The lob landed at none |
| `options_abc.txt` | `lp_options.py` on those sites: A, B and C side by side |

## scripts/

The park's makers: `lob_peak.py` (the sim and the data), `lob_peak_schema.py` (Tools' grant), `lob_peak_check.py` (the rows). Also the trimmed check `lp_fast.py`, the tower-line probe, the options sum, and the runners `lp_go.sh` and `lp_gates.sh`.
