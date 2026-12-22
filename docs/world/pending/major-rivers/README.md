# Big rivers on gen 3, parked off (World, 21 December)

`major-rivers.patch`: 3 to 5 big rivers a planet, chosen by count, with the gen 3 faults (C to F) mended and craters that open into a river filling to its level. Behind `rivers.json` `enabled`, which stays **false**: nothing runs and no hash moves. The page is `docs/world/rivers.md`, last section (in the patch).

**Not run in Godot.** No GDScript in it has been parsed. The data check, the world-checks list and the statics list pass.

After the reset: an import pass (it makes the new check's `.uid` file), then `major_rivers_check`, its `--negative-control`, `rivers_check`, the water and lake checks, and a parity run with the switch off.

Over `trench-by-force/`, `bones/`, `wall-span/` and `line-turn/`, expect only the lists in `tools/world-checks.json` to collide (keep every name).
