# Park 0: the field's memo forgets the planet dials

World, 21 December 2026. **Status: written, not yet run.** Apply alone and first.

**The fault (from code).** `WorldField.of` keeps a planet's height field under the seed and size only. The planet itself is kept per dial setting. So a second match in one session on the same seed with another water, climate or cities step can stand on the first one's ground, and two PCs whose sessions differ would disagree.

**The fix.** The planet remembers the dials it was made with (`Planet.dials`), and the field is filed under them. `sim/world/field.gd`, `sim/world/planet.gd`, three rows in `dials_check`. With no dial turned, every key is what it was, so no hash moves.

**Owed before landing:** a two-dial reading before and after in Orb's state, and `dials_check`.
