# Netcode's line for the walls trial row (Netcode, 2026-12-19; re-cut 2026-12-21 on today's main)

**What it's for:** Tools adds the trial row `walls` (`data/combat/depth.json` `"walls"`, false to true; ADR 0015). It's a sim switch, so `net/tools/trial.gd` must turn it on for a trial match, or `trial-switches --check` fails. It lands in the same push as Tools' `docs/tools/pending/walls-row/`. Simulation's walls are on main (b7049e901).

| Patch | Files | Applies on |
| :--- | :--- | :--- |
| `walls-trial.patch` | `net/tools/trial.gd`, `docs/net/trial-setup.md` | main af27d5cf6, alone. 0 CR bytes |

The three cuts of 19 December (before and after Rendering's crater-bands and see-through) are replaced by this one: both of those landed, and `NOT_SIM` has grown since, so none of the old cuts applied.

## The change (unchanged from the first cut)

- **Per match, as `flee`, `beamSeg` and `well` are.** `SETUP` gains `"walls": true`, and `PER_MATCH` gains `"walls": "walls"`.
- **Why per match:** `SimCore` (`sim/core/sim.gd` `_mHead`) copies `setup.get("walls", SimDepth.walls())` into `S.wallsOn`. A trial match therefore has the walls on whatever the data says, and the key is in its match key.
- **Builds that differ refuse each other:** `SimReplay.dataHash` folds `depth.json` in whenever the walls are on, so two PCs whose builds differ refuse each other at the hello.
- **The Pile-On trial has them too:** `pileOnSetup` merges `SETUP`.
- **Note for Simulation:** `fall_flight_check` and `horde_body_check` merge `NetTrial.SETUP` into their trial scenarios, so those play with the walls on too.
- **`docs/net/trial-setup.md`:** the per-match bullet names it.

## Checked (scratch copies of main af27d5cf6 + this + `wall-contact` + Tools' `walls-row` as parked; one Godot at a time, below normal)

- **`trial-switches --check`** with Tools' row: "52 row(s) fit this tree and Netcode's trial setup knows each". Without this line: "walls: net/tools/trial.gd does not know it", FAILED. Self-test: 17 ok.
- **Orb's state** (`orb-state.mjs`): 58 keys of 55 rows, 0 wrong; `depth.json` `walls` true.

| Run | Main's data | Orb's state |
| :--- | :--- | :--- |
| `rollback_check --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | **PASS**, 120 comparisons | **PASS**, 120 comparisons |
| its negative control (`--ticks=600 --profiles=p120,far`) | PASS, 8 caught, 0 missed | |
| `rollback_check --setup=pileon` (the same line) | | **PASS**, 120 comparisons |
| its negative control | | PASS, 8 caught, 0 missed |
| `desync_check --setup=trial --seeds=auto --ticks=720`, lan and p120 | **PASS** both, 5 runs, 11 checkpoints | |

These matches never touch a wall: the trial's world has no building across the fighters' line. So they prove the switch keeps both PCs in step, not that wall contact does. **Wall contact does not yet:** see `docs/net/pending/wall-contact/README.md`. Turning the row on in Orb's copy before Simulation's fix risks a desync in LAN or online play wherever the line crosses a building.

## Not shown
- `enet_check` (CI only).
- Encounter's `walls-director` and `walls-sends` are not on main and not in these runs; nothing here reads them.
