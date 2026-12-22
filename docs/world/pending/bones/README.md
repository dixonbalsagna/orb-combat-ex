# Park 1: the bones, off

World, 21 December 2026. **Status: `bones_check` run, 0 failed** (0.46 ms a blow warm, 15.6 ms with nothing read). `grant-tools-cases.patch` is Tools' file (the schema's cases; without it the data check fails; beside the trench's, keep both sets). Contract: `docs/world/planet-with-bones.md` section 1 and `docs/architecture/broken-ground-contract.md`.

`sim/world/bones.gd` (`WorldBones`), `data/biomes/bones.json` (`"enabled": false`), its schema, `sim/world/tools/bones_check.gd` (listed in `tools/world-checks.json`), and one field on `Planet` for the column cache. Nothing reads it, so no match or hash changes.

**Built:** the column at 128-unit nodes blended by one rule; materials with look, break word, repose, Audio's sound and pitch, and a pointer to Art's colour; uneven beds at one ordinary thickness with one rust seam a sequence; provinces from plates and height only; the blow's ring of 29 points; a 4,096-column cache.

**Not built:** built ground (`over`), and anything that reads the bones.

**Owed before landing:** the world job.

**Condition (21 December).** A skid stops dead at ground steeper than 45° measured over one step (`WorldContact.stepContact`), so stepped walls and steep edges would make every crater ramp a wall. **No ledge and no steep edge ships until the slope is read over two body heights** (`../wall-span/`). Nothing here shapes the ground; it binds the parks that will (craters' ledges, park 2).
