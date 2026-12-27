# Towns on the changed ground

With the planet change on (new ocean, rivers, floods and ranges, set `new-planet`), the usual random search would put towns on the new mountains and seas and lose many buildings. So the towns are placed once, ahead, and read from `data/biomes/places-new-planet.json`.

## The rule
- Each town starts where it stands today.
- It moves only if it would hold fewer than 98 in 100 of today's buildings there, to the nearest spot that serves and, of those, the ground a town would choose (the same site score as the generator: no sea, ice, volcano or high range at its middle, no polar cap it wasn't in).
- Within about 12,000 units. It goes further only if it would otherwise keep under half its buildings.
- A town may stand closer to its neighbour than the generator's gap only if it can't otherwise keep nine tenths.
- No house stands with a corner or a side in a pond, or on a big river or its bank (this holds only with the change on).
- A planet still under 95 in 100 after that gets a second pass with no limit on distance.

With the change off, nothing reads it, and the planet is today's to the byte.

The file records what it was made from (`made`: one mark for each data file). With the change on and a mark out of date, the towns are drawn as if there were no table, the log names the file that changed, and `places_check` fails a row naming it. A file the change switches is marked by its numbers, not its `enabled`; `rivers.json` counts only while the big rivers are on, so a table made with rivers serves with them off.

## What it keeps
`places_bake.gd` counts each town by itself. A real match also lays the towns near the ring by the ring's own rules, so its total runs a few in 100 lower, and differs from ring to ring. Planet 7 at medium was placed at 1.03 for that reason (`--want=1.03`).

| Size | Planets under 95 in 100 | Why |
| :--- | :--- | :--- |
| Small | Planet 12, 86.5 | Its two cities stand half in the sea or on steep ground wherever on the planet they're put. |
| Medium | none | |
| Big | none | |

Every kind of building each town had, landmarks included, is still there.

## Baking it again
Needed after a change to any file in `made`, before `starts_bake.gd`:

1. With the change off: `godot --headless --path . --script res://sim/world/tools/places_bake.gd -- --today=<file>`
2. With the change on: the same script with `-- --from=<file>`, then `--planets=7 --sizes=medium --merge --want=1.03`.
3. `places_check.gd` says whether the table is current and what the planets keep.

## First fights
The first-fight starts on the changed ground were chosen by real throws (`docs/design/rulings-2026-12-22.md` section 5): tiers 1 to 4, both ways, 8 good of 8. They are `starts.json` `sets.new-planet.throwPick` (medium) and `throwPickBig` (big). Small has no thrown first fight of its own.
