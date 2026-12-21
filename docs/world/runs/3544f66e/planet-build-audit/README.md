# Planet build audit tools (World, 2026-12-21; step 0 of docs/world/planet-while-you-choose.md)

Report: `docs/world/planet-build-audit.md`.

- `planet-build-audit.patch`: `sim/world/tools/statics_census.gd` (the statics census, a helper) and `build_probe.gd` (one cold build: stage A and B times, memory, the statics each wrote), their `.uid` files, and two `leaveOut` lines in `tools/world-checks.json` (no verdict, run by hand). Applies on main f7d9aef04 (`git -c core.autocrlf=false apply --check`). `world-checks.mjs --verify`: ok, 130 run, 37 left out. 0 CR. No game file is touched.
- `timing-marks.patch`: marks in `sim/world/planet_world.gd` that split the world piece's time (what section 3 of the report reads). **Scratch only, never applied to the repo**; it is kept so the reading can be repeated on a scratch tree.

Run (scratch tree, one at a time, below normal priority, a fresh run-data folder for a cold read, the same folder again for a warm one):

    nice -n 10 bash tools/godot-run.sh --time-limit 900 --path . --script res://sim/world/tools/build_probe.gd -- big 3 [census]
