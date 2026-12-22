# Bodies and buildings with the walls off: the touch-down read

World and Environment, 21 December 2026, night. Ruling (Executive Producer): **the next copy starts at touch 3.**

## Setup, as it was run

- HEAD `b8f684d18` with Simulation's three patches in `docs/sim/pending/meet-without-walls/`.
- Orb's state (`tools/orb-state.mjs`), with `data/fight/meet.json` `enabled` true and walls off.
- Planet 7, generation 3, `net/lan.gd`'s `SETUP` with the touch named; computer level medium.
- Three seeds a row (101 to 103), each capped at 7 minutes.
- **Pile-On** is two scripted pads (QA's "mixed" pads from `qa/godot/pile_reads.gd`). A **duel** is computer against computer.
- "Near" is standing buildings across the fighting line within 2,000 units of the pair. A "send" is a knock-back, a juggle or a launch.

## The table

| Mode, touch | Across at the start (near) | Near after a course turn | First send to meet a building | Sends that meet, a minute |
| :--- | :--- | :--- | :--- | :--- |
| Pile-On, 1 | 15 (0; nearest 64,000 units) | 2 to 6 | 115 to 196 s | 2.4 to 5.4 |
| Pile-On, 2 | 0 | 0 to 4 | 110 to 134 s (one launch at 5 s) | 1.4 to 3.9 |
| **Pile-On, 3** | 0 | 2 to 8 | 110 to 155 s | 4.6 to 5.9 |
| Duel, 1 | 15 (0) | 0 to 4, often 0 | 208 to 251 s, or never | 0 to 0.4 |
| Duel, 2 | 0 | 0 to 4 | 197 to 263 s, or never | 0 to 0.8 |
| Duel, 3 | 0 | 0 to 4 | 170 s, or never | 0 to 0.9 |

- **Straight and aimed (Pile-On, a match):** about 1,200 straight sends, of which 9 to 41 meet a building; 4 to 13 aimed, of which 0 to 4 meet. Straight sends do meet, once the line has turned.
- **A duel makes about 15 sends in 6 minutes**, so it meets little whatever the start.
- **The first turn** in Pile-On comes at 93 to 110 s (the first wave's end). Before it there is nothing near to crash into at any touch.
- **The opening at 3:** nobody inside a building, none across the line within 2,000, one low house in front, open sky.

## Start positions 0 to 20 (at the start only)

Only **touch 0** has a building across the line near the start: 6 within 6,000 units, the nearest 4,500, forest, nothing over 9 body heights near. Touches 1, 12, 14, 15, 18 and 19 have some, all over 32,000 units off; the rest have none.

**Touch 0, played, does not replace 3** (it would have had to meet a building inside the first minute on every seed). Pile-On first meets at 80 s and 142 s on two seeds; duels on those seeds never meet one.

## Where a moved start would be read

`data/biomes/world.json` `fixed.touch`; `net/lan.gd` `SETUP`, `SETUP2`, `SETUP2X` (both PCs from one build); `render/core/main.gd`'s default for `touch`.
