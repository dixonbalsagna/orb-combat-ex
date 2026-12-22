# Park 0: the field's memo forgets the planet dials

World, 21 December 2026. **Status: run and passed.** Apply alone and first.

**The fault (from code).** `WorldField.of` keeps a planet's height field under the seed and size only. The planet itself is kept per dial setting. So a second match in one session on the same seed with another water, climate or cities step can stand on the first one's ground, and two PCs whose sessions differ would disagree.

**The fix.** The planet remembers the dials it was made with (`Planet.dials`), and the field is filed under them. `sim/world/field.gd`, `sim/world/planet.gd`, three rows in `dials_check`. With no dial turned, every key is what it was, so no hash moves.

## Verdict (21 December, 23:22): land it

**The fault, read before the fix** (Orb's state, seed 101, planet 7, touch 3). A water-2 match played after a plain one did not stand on the same ground as a water-2 match alone: ground hash 3206814908 against 2856598113, base 671643256 against 2124299478, 2,649 buildings against 2,032. With the climate dial the two already agreed, so the fault showed with water only; the cities dial was not read.

**After the fix,** both pairs agree in ground, base, buildings and state hash.

**Checks, on HEAD plus this patch, all 0 failed:** `dials_check`, `field_check`, `planet_world_check`, `field_cache_check`, `field_load_check`, `cache_warm_check`, `field_plan_check`, `field_subcap_check`, `field_crater_check`, `field_scorch_check`, `field_records_check`, `field_water_check`, `field_lot_check`, `field_crack_check`, `field_trench_check`.

**Saved field files.** A stale field could have been saved to disk under the other setting's name (from code, not tested). The load reads six nodes fresh from the planet and throws the file away if they differ, so nothing needs deleting.

**LAN:** by code, two PCs whose sessions had played different settings could stand on different ground before this; with it, the field follows the settings. Not tested over a network.
