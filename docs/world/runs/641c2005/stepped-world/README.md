# Stepped world park (World, 2026-12-21)

Report: `docs/world/stepped-world.md` (what, the proof, the times, what is left, the grants).

- `stepped-world.patch`: World's own files (planet_world.gd, waterrec.gd, world_step_check.gd and its .uid, build_probe.gd, tools/world-checks.json).
- `stepped-world-grant.patch`: Simulation's `sim/core/sim.gd` and Rendering's `render/core/sim_host.gd`. Needs their yes.

Both `git apply --check` on main 9c97bf4eb. 0 CR. Apply the World patch with or after the grant (the check calls `MatchJob.pgj`).
