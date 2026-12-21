# Park: stepped world, round 2

World's park. Apply after docs/world/pending/stepped-world/ (both patches). `git apply --check` is clean on main 418dc2825 with round 1 applied.

- `stepped-world-2.patch`: sim/world/{field,plan,planet_world,waterrec}.gd, tools (world_step_check, build_probe, dig_probe), tools/world-checks.json (dig_probe in leaveOut). World's files only; no grant needed.
- Read: docs/world/stepped-world-2.md.
- After landing: re-run world_step_check, parity, load_split, then the World checks.
