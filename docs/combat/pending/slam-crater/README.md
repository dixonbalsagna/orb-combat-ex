# Parked, off: the slam's and the spike's crater grow with tier

Combat, 21 December 2026. The why is in `docs/combat/blows-on-ground.md` §5.1, agreed with Game Design's `docs/design/ground-that-breaks.md` §1.2. It's for after Orb's copy: the first ground change to land.

**Today** Pile-On's slam digs a 4.7 bh hole at every tier, because its crater comes from its fixed falling speed. The brawl's spike is the same, at 4.3. **With this on** the crater comes from the fighter's energy, and the fall looks and feels the same.

| Crater radius on soil, bh | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| Pile-On slam, today | 4.7 | 4.7 | 4.7 | 4.7 |
| Plain slam, on (1/8) | 1.9 | 2.7 | 3.7 | 5.2 |
| Charged to level 1 (1/4) | 2.7 | 3.8 | 5.2 | 7.3 |
| Level 2 (1/2) | 3.8 | 5.3 | 7.4 | 10.4 |
| Level 3 (all) | 5.4 | 7.5 | 10.5 | 14.6 |
| Brawl's spike, today | 4.3 | 4.3 | 4.3 | 4.3 |
| Brawl's spike, on (1/4) | 2.7 | 3.8 | 5.2 | 7.3 |

At half power; an empty bar is about an eighth smaller and a full one an eighth bigger.

## The patch

Three patches, one an owner, cut from bf73a7b67. They touch different files, so the order doesn't matter, but **all three land together:** the data check refuses the new keys without the schemas.

| Patch | sha1 | Files |
| :--- | :--- | ---: |
| `simulation.patch` | 34dc8f543c67 | 4 |
| `encounter.patch` | 2127a31966e4 | 4 |
| `tools.patch` | 0bf06fedab23 | 2 |

| Owner | File | What |
| :--- | :--- | :--- |
| Simulation | `sim/core/juggle.gd`, `state.gd`, `hash.gd` | `slam()` takes the blow's charge level and keeps its crater's energy on the body. Hashed only with the switch on |
| Simulation | `sim/core/tools/juggle_check.gd` | Rows for both, off and on, at four tiers and four charge levels |
| Encounter | `sim/director/horde.gd` | The slam gets the blow's level, which was dropped before |
| Encounter | `sim/director/brawl.gd` | The spike's crater |
| Encounter | `data/fight/horde.json` `juggle.slam.craterShare`, `data/director/interrupts.json` `spike.craterShare` | The switches, both **off**, and the shares |
| Tools | the two schemas | The new keys; a share over 1 is refused |

- **Two switches,** so Pile-On and the brawl can be judged apart. There's no row in Orb's trial list yet; Tools adds one each when they're wanted.
- **It does nothing with the energy model off.**
- A slam by a shot counts as plain.

## Gates

`load_split` passes. **`juggle_check`, which has the new rows, hasn't run yet;** it and its negative control are queued. Data check: 372 files, 0 errors, self-test 10,819 of 10,819.

Still owed after those: the golden run (off must be the same match to the bit), `horde_check` and Rendering's 15 checks.

**Before either switch goes on:** the look gate, with a side-by-side of a slam at tier 1 and tier 4. At tier 1 a plain slam's hole gets less than half as wide, which is the point, but Orb should see it.
