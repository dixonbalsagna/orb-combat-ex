# How many bodies?

The measuring behind [more than four base bodies](../../docs/research/more-than-four-bodies.md) (Research, 2026-12-21). Reads the game's own body and poses; changes nothing in the game.

1. **Take the body and poses out of the engine.** The tree has to be imported, so use a scratch copy of the commit you want: `bash tools/godot-run.sh --headless --path <tree> --script <full path>/research/body-count/dump.gd -- --out=<full path>/research/body-count/dump.json`. The file is 1.3 MB and isn't kept in git. The page's numbers are from commit 6757542b3.
2. **Run a job:** `node research/body-count/run.mjs <job>`

| Job | What it prints |
| :--- | :--- |
| `shapes` | How much a change of thickness, height or stance changes an outline |
| `count` | The best the closest two of the looks can be on 1 to 8 bodies (about 5 minutes) |
| `pairing` | Which fighter goes on which of the six |
| `arms` | Strikes whose arms pass into a thicker trunk |
| `lengths` | How far a blow lands from its mark with longer or shorter limbs |
| `cost` | Triangles and build time for one body |
| `picture <file.svg>` | The picture on the page |

The eleven looks in `run.mjs` are rough blocks after the table in `docs/art/weight-and-line.md`. They are not designs. Bolus is left out until Orb picks his shape.
