# Shallow band: dug ground under sea level is water from the first unit (window 10)

EP's pick over flood-on (2026-12-07). Built and gated on the 9b window tree (f27e3e6eb, parks 1 to 14 and World's w9b-ground-pins). **Simulation certifies it in window 10.**

## The change

`shallow-band.patch` (sha1 31b73724472c91d6dc3cae0dc7fa2a7088af632d): one function, `SimField.nativeDepth` in `sim/core/field.gd`. That file is Simulation's, so it needs a grant.

The water sheet already draws the sea over any ground under sea level. The sim called ground wet only below 18.75 under it, so a dug floor in between looked wet and played dry. Now ground the fight dug is wet from the first unit. Ground that lay there before the fight keeps the old shore line.

## What a player sees

The water itself doesn't change. A body entering shallow dug water now splashes and rings, and it can be slowed or skip there.

Posed scene: a groove dug to about 6 under the sea on the default line, and a fighter thrown into it.

- Before: the body passes over the groove as dry ground, then skips off a deeper pocket at tick 54.
- After: it splashes into the water at tick 46, doesn't skip, and slides about 50 units further.

So a skip that used to happen off a deeper pocket can now be lost, because the body is already in the water when it gets there.

Pictures (before on the left, Reduce flashing on): `docs/world/img/shallow-band/splash-before-after-t50.png` (2.8% of pixels differ) and `skip-before-after-t62.png` (8.5%).

## Gates

Records are in `docs/world/runs/shallow-band/`.

| Gate | Result |
| --- | --- |
| World checks (`world-checks --run`'s list, verdict by `tools/gate.mjs`) | 112 of 112, `sea_level_check` among them |
| Golden | **moves**: 0db715f4 to 04b2a810. Only match 1 of 9 differs, from checkpoint 104 of 151 |
| Parity against the new golden | passes |
| Rendering's set, `feet_check` small and big, `horde_draw_check`, cover, lake | pass |
| `feet_check` default, `water_tile_check` | fail, with the same lines with and without this patch (the opening band causes them; see below) |
| Flash analyser, before and after, Reduce flashing on and off | 4 of 4 pass, general 0.5 in each |

The golden did not move when the same patch was built on f27e3e6eb plus the opening band alone. It moves on the full 9b tree.

## Not caused by this patch

`feet_check` (default) and `water_tile_check` pass on plain main and fail on main plus the opening band alone. The EP was told on 2026-12-07 and has Rendering on it.
