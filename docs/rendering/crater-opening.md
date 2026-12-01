# A crater that opens over time, with the sim and the picture agreeing

Rendering, 2026-11-30, at the EP's ask: thinking only, no runs. This is the next lever for aiR107 after cap-every (`runs/e7303f5d/cap-every.txt`). It is on hold behind Camera's no-shake and pan-cap readings.

**Today.** The sim digs a crater in one tick. On the planet store a crater is a record holding its time `t` (`sim/world/store.gd`), and the ground is the field plus `WorldStore.heightDelta`. The picture opens a bowl over 0.25 s on a clock of its own (`tile_bowls`, `RenderLook.TILE_BOWL_OPEN`). The two disagree for that quarter second, which is why `RenderTileGround._bowls` snaps a bowl open under a body.

**The rule.** The sim's ground opens. Each crater record's bowl, rim and apron are scaled by a share that rises from 0 to 1 over `open_s` after its `t`. That is a pure function of the record and the sim's clock, so the store and its hash don't change. The picture draws the same share from the same record and clock: `cb_now` becomes the sim's clock and `cb_open` becomes World's `open_s`. The render-only clock and the snap go.

**How long.** The flash check counts a change that reaches 0.1 within 60 frames, and aiR107's hill changes by 0.13 to 0.18. A straight-line opening must last 1.3 to 1.8 s, and an eased one about 1.5 times that. One second would still be counted, so the lever only works nearer two seconds.

| Owner | Part |
| :--- | :--- |
| **World** | The share in `heightDelta` and `parts`, and its length and curve in `craters.json`. Which readers see the opening ground (standing, water, cover, trees, footings) and which see the finished bowl (relief, the shaft cap, a repeat blow, the flood level). Water held off until the floor is open. A rule for the intro's craters, since the clock stands at 0 through the intro. |
| **Simulation** | The clock. `SimField`'s memos are rebuilt on the store's hash, so they must not serve a point under an opening bowl. A body on the ground rides the floor down. The golden moves, so this needs a GW window. |
| **Rendering** | Draw by the sim's clock and World's share. Re-bake the tiles where a groove crosses an opening bowl. Re-read the ground in every drawing that keeps it between reads (the sinking fault's lesson). Feet check, flash and look gates. |
| **Art, VFX** | Colours follow the geometry, never a fade. Dust covers the opening. |
| **Game Design, Combat** | A body slammed into a crater rides the floor down: does that read as weight? |
| **Orb** | The ground slumps over about two seconds instead of being dug at once. |

**Risks.**
- A two-second slump may read as the slow wipe Orb rejected.
- If World misses a reader, a fighter stands on a floor that isn't there yet.
- The memo bypass under the biggest crater has a cost Performance should measure.
- The camera's own 0.5 of aiR107's 4 is untouched.
