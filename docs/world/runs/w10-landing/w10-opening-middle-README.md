# The opening in the middle band: **held for a ruling** (World, 2026-12-08)

**Dropped (2026-12-08): Game Design ruled C, the hovering start.** The three `w10-opening-middle*.patch` files here are a record only. The build for the ruling is the `w10-hover*` patches in this folder (see `HOVER.md`).

Brief: Game Design's (a) in `docs/design/rulings-2026-12-08.md`. Base: `land-w9b` (`ce31d7ac8`; its sim, data and tools are the same at `f2bf6037e`).

**The patch here fixes the opening but fails the places bar.** Game Design asked to hear back if the town rows can't hold, so don't apply it without a new ruling.

## What the patch does

The pair starts 900 apart on the ground (12.0 body heights), so any slope between the two spots pushes them past the middle band. The patch keeps the landing point and turns the fight's line to one on which the two spots stand level. Building plots and lakes are laid afterwards, so in 3 of 45 openings the pair also moves up to 448 units along the line.

## Rows

| Row | Bar | Window 9b | With the patch |
| :-- | :-- | :-- | :-- |
| O1: openings in the middle band, at most 12.0 bh | 45 of 45 | 34 of 45 (default 15.9) | **45 of 45** (12.00 to 12.01) |
| O2: first tap of X, Y or B taunts | never | 33 of 135 | **0 of 135** |
| First by a building, median (off / on) | 90 s or less | 45 / 73 s | 50 / 56 s, passes |
| By a building | 35 to 65% | 49.2 / 47.6% | 47.3 / 48.6%, passes |
| Never by a building | 2 of 96 or fewer | 0 / 0 | 0 / 0, passes |
| **Places: matches with a town over 30%** | 10% or fewer | 1.0 / 4.2% | **27.1 / 13.5%, fails** |
| **Places: matches with a town over 50%** | none | 0 / 0 | **1 / 4, fails** |
| Medium length, median (p10) | reported | 359 (291) / 354 (290) s | 346 (282) / 332 (281) s |

## Why the places bar fails

Today's line through the default landing passes a village and a city, and few towns lose a large share of their buildings. A level line there has to run another way: seven such lines meet the ring's minimum, all within a few degrees of each other, and they pass small towns (the ones hit have 17 to 39 buildings).

## Two other ways, screened (48 matches, switches off)

| Way | Places over 30% / over 50% | First by a building | By a building | Median length (p10) |
| :-- | :-- | :-- | :-- | :-- |
| B: move the landing until a usual line is level | 27.1% / 7, fails | 38 s | 52.4% | 357 (304) s |
| **C: the lower fighter starts in the air, level with the other** | **0% / 0** | 35 s | 50.5% | 361 (286) s |

**C keeps the planet, the line and the towns exactly as they are,** and its distance is 12.0 by construction. What it costs:

- One fighter starts hovering: about 10 body heights over their ground in the default match, up to about 17 on other openings. That is a change in what the player sees.
- It isn't World's to build alone. It lives in Simulation's start code, and the entrance lands both fighters on the ground, so the lower one would have to stop or rise in the air (`sim/core/intro.gd`).
- Only QA's no-intro start was screened (`hover-screen.diff.txt`). The game's normal start is **not built**.

## If the patch is chosen after all

- Apply order: `w10-opening-middle.patch`, `-sim-grant.patch` (one line in `sim/core/sim.gd`) and `-tools-grant.patch` together.
- `shallow-band` stands alone: different files, either order. I'd apply it after.
- Done: all 113 world checks, `level_start_check` among them. Start spots in water 12 → 13 of 90. A match's setup time is unchanged.
- **Not done:** the golden, Rendering's checks, and a before and after picture.

Records: `docs/world/runs/w10-opening-middle/`.
