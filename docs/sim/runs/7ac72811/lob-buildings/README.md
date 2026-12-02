# Records: a lob over real buildings, and row 7's batch (Simulation, 2026-12-02)

The park is `docs/sim/pending/lob-buildings/`. All runs used `tools/godot-run.sh`, headless, at below-normal priority, one Godot job at a time, each with a fresh data folder.

**The trees:**
- `lb`: main 7ac72811 (an export) with the patch.
- `w4b`: an export of the EP's combined tree s472 as built (window 4's eight pieces and the 39 parks after it), with beamseg-trial's re-cut swapped in. The patch was applied for the run and taken back out afterwards.

## checks/

| File | What |
| :--- | :--- |
| `main_full.txt` | `ballistic_check` on main + the patch (8e26ff73): **56 of 56**, 10 computer matches |
| `s472_full.txt` | the same on s472: **56 of 56**, 27 computer matches |
| `first/main_full.txt`, `first/s472_full.txt` | the first cut (the rows only, the batch still capped at 20): main 56 of 56; s472 55 of 56, failing row 7's batch with 0 of 0 |
| `rows_alone.txt` | the three rows alone (a trimmed copy of the check, `lb_fast.py`), before the last wording change |
| `rows_negative.txt` | the negative control (`lb_neg.py`): with the lob's peak at 1 bh after the sites are chosen, the lob row fails, its shot ending on a roof |
| `run.log` | the runner's lines for both full runs |

## probe/

| File | What |
| :--- | :--- |
| `arena_buildings.txt` | the arena's 96 standing buildings in reach of the fight plane: height, width, gaps to their neighbours, the ground (`lb_arena_probe.gd`) |
| `default_buildings.txt` | the same for the default planet, seed 41. The run also took seeds 4, 11, 7 and 23, which gave the same planet; this keeps the first. That run's version of the probe took the world as a user argument, a small edit made in the tree and not kept |
| `sites_flying_1.5bh.txt` | each site's clearance with the fighters 1.5 bh up: none clear, which is why the rows fly at 2.5 bh |
| `batch_main.txt`, `batch_s472.txt` | row 7's batch, seed by seed over 51 to 110 (`lb_batch_probe.gd`): charged shots fired and how many met the ground |

## scripts/

The patch's maker (`lob_building.py`), the trimmed check and the negative control (`lb_fast.py`, `lb_neg.py`), the two probes, and the runners (`lb_go.sh`, `lb_batch.sh`).
