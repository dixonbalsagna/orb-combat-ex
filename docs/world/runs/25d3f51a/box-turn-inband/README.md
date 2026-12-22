# box-turn-inband (World, 2026-12-20): the box-turn check reads the index as the game does

Simulation's note: `box_turn_world_check` picked its walls with `WorldStructures.inBand(S, b.z, b.d)`, without the building's width. With the walls on (ADR 0015) `inBand` takes a fourth argument, the width, and indexes a building whose footprint reaches the fighters' line; the check's choice of buildings then differed from the game's.

    git -c core.autocrlf=false apply docs/world/pending/box-turn-inband/box-turn-inband.patch

**Apply with or after `docs/sim/pending/walls/grant-world-inband.patch`** (the four-argument `inBand`). On main alone it does not compile, which is why it rides with the walls stack. One line, `sim/world/tools/box_turn_world_check.gd`; nothing else changes.

## Checked (scratch copy of 142a9954a with the grant, and a stub for `S.wallsOn` standing in for Simulation's walls park)

- Walls off: `box_turn_world_check` 0 failed; `--negative-control` 32 fail, as before.
- **Walls on, 21 December, on 4f70a7572 + batch 2 + Simulation's walls re-cut (`walls.patch`, `grant-world-inband.patch`, `grant-tools.patch`) + this patch:** `box_turn_world_check` 0 failed with `depth.json` walls false and with it true (the probe showed 375 of 3,055 buildings indexed with walls on); `walls_check` 0 failed. **`grant-world-inband.patch` (548407cb) read and OK'd by World:** walls off, `inBand` is the old test to the bit; walls on, a building whose footprint reaches the fighters' line is indexed too.
- Not mine, for the EP: `sim/director/tools/walk_check.gd:122` (Encounter's) has the same three-argument call.
