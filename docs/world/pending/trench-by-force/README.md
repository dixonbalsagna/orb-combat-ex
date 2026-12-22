# The skid's trench by force, off

World, 21 December 2026. **Status: revised 21 December after its first run; the revision is not run.** For after Orb's copy: it moves hashes when on. What it does: `docs/world/trench.md` (in the patch).

`sim/world/trench.gd`, `data/biomes/trench.json` (`"enabled": false`), its schema, `sim/world/tools/trench_check.gd` (listed in `tools/world-checks.json`, with a `--negative-control`), and small changes in `store.gd`, `globe.gd`, `crater.gd` and `contact.gd`, all World's. `grant-tools-cases.patch` is Tools' file (the schema's cases; without it the data check fails). On top of this version, Combat's `slanted-landing/` misses at one line only, `trench_check`'s time in `tools/world-checks.json` (40, now 180).

**First run (the first version):** 2 rows failed, and Combat found the body riding into its own trench. None of the old rows would have caught that: none moved a body with the switch on and off. The revision, and the rows that now would, are in `docs/world/trench.md`.

**Owed before landing:** `trench_check` and its control, the world job's hashes with the switch off, and pictures of one skid on and off (Rendering still draws a trench by the mesh's nodes, TR-7).

**Condition (21 December).** A skid stops dead at ground steeper than 45° measured over one step (`WorldContact.stepContact`), so stepped walls and steep edges would make every crater ramp a wall. **No ledge and no steep edge ships until the slope is read over two body heights** (`../wall-span/`).

The trench itself has neither: `maxSide` 0.95 widens it so no side, end ramp or heap reaches 45° (worked out from the profile; `trench_check` has the row).
