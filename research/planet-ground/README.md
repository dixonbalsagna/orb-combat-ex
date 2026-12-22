# Planet and ground: the lab

Research, 21 December 2026, for `docs/ep/proposals/planet-and-ground.md` (stream 2). It cuts a patch from our own generated planet, gives it layers, and breaks it, so each kind of ground breaks its own way. Plain JavaScript, run with node, no browser. Nothing here is in the game.

**Start with the pictures:** `img/skid.png` (the trench a skidding body leaves, on eleven grounds), `img/fight.png` (rock and soil from the fight's own camera), `img/all-kinds.png`, then `img/all-kinds-grey.png` (the same with the colour taken out: if two looked alike there, their shapes would not differ enough). What was learned is in `FINDINGS.md`. When blow order matters and when it doesn't is in `ORDER.md`. Numbers for each of World's 24 materials are in `rules/materials.json`.

| Run (from the project folder) | What it does |
| :--- | :--- |
| `node research/planet-ground/run.mjs <kind>` | three sheets for one kind: two craters side by side with a cut-through, six blows from above, one full-power hit. About 10 s |
| `node research/planet-ground/scenes.mjs [skid] [slide] [river] [climate] [ridge] [mesh]` | the scenes that cut across kinds |
| `node research/planet-ground/sheet.mjs` | every kind under the same blow, in colour and in grey |
| `node research/planet-ground/check.mjs [kind]` | the rules that may not break: ground that has been dug is never lifted, the order of blows does not matter, the same place always reads the same |
| `node research/planet-ground/check-big.mjs [kind]` | the same on real hills, with blows up to 8,320 units in radius, in three orders |
| `node research/planet-ground/check-scenes.mjs` | the same for slides and rivers |
| `node research/planet-ground/order.mjs` | thirteen ways of adding up blows, in every order: which ones depend on who came first |
| `node research/planet-ground/measure.mjs` | bedded rock: ledge width against bed and force, wall, outline, how far edge slabs lean |
| `node research/planet-ground/fight.mjs [kind ...]` | rock and soil from the fight's own level camera, or any kind named |
| `node research/planet-ground/reads.mjs` | bedded rock: how far the picture is from what the match could read, and that no slab stands too tall on the fighters' line |
| `node research/planet-ground/sizes.mjs [kind]` | the hole each kind really leaves, against the size asked and Game Design's |
| `node research/planet-ground/cost.mjs [kind]` | how many steps one point of ground costs |
| `node research/planet-ground/budget.mjs [work] [grid] [pieces] [whole] [edge] [match] [shared] [pile] [pic]` | what broken ground costs in a fight, and the savings: `BUDGET.md` |
| `node research/planet-ground/godot/compare.mjs` | the bedded-rock rule in GDScript (`godot/block.gd`, which nothing loads) against the lab at 8,000 places, and its speed |
| `node research/planet-ground/precision.mjs [kind]` | how long a big slam's patch takes to work out, and whether rounding changes it |
| `node research/planet-ground/sites.mjs 7 [name]` | cuts the patches again from planet seed 7 (needed only for a new place) |

**Kinds:** `layered` (bedded rock), `rock` (bare, massive), `column` (ordinary soil over bedded rock, cold or warm), `sand`, `ice` (on water), `permafrost`, `wet`, `forest`, `volcanic`, `city` (a street).

**How it is put together.** A blow is only a smooth depth (`lib/world.mjs`). A kind (`kinds/`) turns the healthy ground and that depth into the ground that is left; its numbers are in `rules/`. A fresh crater also throws its edge up (`W.rise`), in pieces of its own material, and never on ground that has been dug. Slides (`lib/slide.mjs`) and rivers (`lib/river.mjs`) are each worked out once, when the blow lands, and kept as one small record. `lib/draw.mjs` makes the pictures and feeds nothing back. Helper notes, one per kind, are in `notes/`.

1 unit is about 2.4 cm; a fighter is 75 units tall. Colours are Art's tones where there is one; the light and the camera are for reading shapes, not the game's look.
