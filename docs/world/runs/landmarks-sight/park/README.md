# landmarks-sight: World's sight brought to the picture

World & Environment, 2026-12-17. The EP's brief (Game Design rulings-2026-12-15 section 4.3: "World's sight is brought to the picture, not the reverse"), from Rendering's [inview-check](../../../rendering/runs/53208ba72/inview-check/README.md).

**Result: a new `WorldLandmarks.sees` agrees with the picture on all 51 of Rendering's entries (19 show, 32 hidden), with no false "shows".** At least 90% was asked.

| Patch | Files | sha1 |
| :--- | :--- | :--- |
| [landmarks-sight.patch](landmarks-sight.patch) | World's: `sim/world/landmarks.gd`, `data/biomes/landmarks.json`, the new `sim/world/tools/landmarks_sight_check.gd` (and its .uid), `docs/world/runs/landmarks-sight/cases.csv`. **Tools' grant:** `tools/schemas/biomes-landmarks.schema.json`, `tools/world-checks.json` | a9802e6d71ca3bd88ec39986ec6e8c5f09dd5578 |

Applies with `git -c core.autocrlf=false -c core.eol=lf apply` (checked with `--check`; 0 CRLF). `inView` itself is untouched, so nothing in a match moves until a caller uses the new functions.

## The design

The picture is taken from a lens, not from the player. So the test asks from the lens, in three steps (`sees`, with `lens` for the point):

1. **The lens:** `back` = 1,400 units toward the viewer along the line's normal N (`DirSwing._frame`'s), at the pair's height plus `rise` = 105.
2. **The frame's bottom edge:** the top's elevation from the lens, over the curve. Below the edge, hidden. The camera's axis is constant in Rendering's 51 views (-6 degrees, from -4.0 to -8.7), so the edge is the axis less half the 30 degree frame, one degree inside: -20.
3. **The ground between:** the straight line from the lens to the top, against the bake's ground (`WorldField.heightBake`, the sea at 0) at samples along the great circle between (every 200 units, 8 to 80). The line must stand `clear` = 40 over it. **The sea-level samples are the curve:** a landmark past the horizon fails there, so the curve needs no test of its own.

`inSight(S, M, N, eyeAlt)` is `inView`'s list cut by `sees`, each entry with its elevation added. **Pure:** reads, no RNG, no writes; the match's hash is unmoved by it (a row of the check).

## Proof

[results.txt](results.txt).

| Run | Agrees | False shows |
| :--- | ---: | ---: |
| The shipped numbers (1,400, 105, 40) | **51 of 51** | 0 |
| Clear 0, or 100 | 51, 50 | 0 |
| Rise 0, or 250 | 50, 51 | 0 |
| Back 1,200, 1,800, 2,200 | 51, 50, 49 | 0 |

The three hidden kinds are each caught: 11 by the ground between, 11 by the curve, 10 by the frame's edge. Every landmark under 3,000 units shows (13 of 13). No result is more than two false hides from the shipped one, so it isn't tuned to a knife edge.

The check ([landmarks_sight_check](../../../../sim/world/tools/landmarks_sight_check.gd.uid)) has six rows: the 51 entries (at least 90%, no false shows); the near ones; raising a top never hides it, lowering a hidden one never shows it; a call writes nothing and answers the same twice; `inSight` is `inView` cut by `sees`; the hand-made world shows nothing. Its negative control (the ground test and the frame's edge taken out) fails the agreement row (19 of 51 agree, 32 false shows). Each of three faults put in the data fails the agreement row: the ground test off (36 of 51), the frame's edge off (1 false show), the lens at the player (44 of 51). `landmarks_check` and `parity.gd` (its lint among them) pass; `world-checks --verify`, `validate.js` and the horde lint are clean.

**The truth is Rendering's.** It comes from one set of 128 views of one planet (small, generator 3) and one camera (53208ba72). It judges a town by its centre, so a town whose houses reach the frame is called hidden. The numbers are data (`lens`), so they follow the camera: **if Camera changes the lens, re-read** (Rendering's tool can be run again; the check's csv is the 51 entries as they stand).

## Cost, and a coast kind

- **`sees`:** about 1 ms warm (0.8 to 1.2, up to 80 ground samples, about 12 us each). **Cold, it is about 100 ms an entry**: a match's first reads bake the field's nodes along the line, once. A caller that asks a few entries once a swing pays that once. `WorldLandmarks.warm` is where to put it if it matters.
- **A coast kind is cheap:** the first land-to-sea crossing along a few rays in the lens (say five, 10 degrees apart, behind the fight, out to 6,500 units, a sample every 200) is about 30 samples a ray, 0.4 ms. **But the sea must be near to be seen:** over a small planet the horizon is at the frame's bottom edge (about -21 degrees at 900 units up), so a coast shows only to about 4,000 units. That is also why sea fills the picture only in the low band. I haven't built it: it needs Game Design to say what a swing to a shore is for.

## Needs

- **Tools:** the grant for the schema (a required `lens` object) and the check's line in `world-checks.json`.
- **Encounter:** the callers. `swing.gd` lines 163, 1109, 1158 and 1185, `horde_check.gd` 4674, 5277, 5319 and 5330 ask `inView` today; each moves to `inSight` with the frame's N (`fr.N`). Their lists will get shorter, so their rows will move.
- **Simulation:** once a caller in the director reads `lens`, `landmarks.json` is read by the step and its data should join the replay's data hash (it says it isn't today).
- **Game Design:** whether a coast kind is wanted.
