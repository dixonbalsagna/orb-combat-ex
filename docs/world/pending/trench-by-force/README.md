# The skid's trench by force, off

World, 21 December 2026. **Status: written, not yet run.** For after Orb's copy: it moves hashes when on. What it does: `docs/world/trench.md` (in the patch).

`sim/world/trench.gd`, `data/biomes/trench.json` (`"enabled": false`), its schema, `sim/world/tools/trench_check.gd` (listed in `tools/world-checks.json`, with a `--negative-control`), and small changes in `store.gd`, `crater.gd` and `contact.gd`, all World's. Independent of parks 0 and 1.

**Owed before landing:** `trench_check` and its control, the world job's hashes with the switch off, and pictures of one skid on and off (Rendering still draws a trench by the mesh's nodes, TR-7).
