# The two hitch causes, and the camera turn (2026-12-21)

Performance and Platform, for the EP. **Read from the code at 2b2a93816 or just before it; nothing was run.** Times marked "measured" are from the named older records; the rest are estimates.

## In short

- **Big crater:** asking for tiles to re-bake has no limit. A patch holds it to the number of tiles there are: `pending/mark-ask/`.
- **Town:** every building a blow changes is redrawn on one frame. A patch spreads it over a few: `pending/town-spread/`.
- **Camera turning in a city:** mostly different work. Neither patch helps an ordinary turn.

## A town changing at once

Last measured on 3 December (web, older code): 56 to 65 ms when 14 to 18 buildings fell, of which view 27 to 32, effects 13 to 15, sim 10 to 11. **Not re-measured since.** Already fixed since then: the shelter search (48e60333d), ground-only visits capped (334ba01a4), the crowd startle (0ef738d7b). Window blow-outs and building stages are already spread.

What remains, likeliest cost first (the order is a judgement from the code):

| # | What | Limit today | Owner |
| :-- | :-- | :-- | :-- |
| 1 | Every changed building in view redrawn the same frame, and its people started running (`planet_view.gd` `_visit_budgeted`, `_set_building`, `_set_crowd`) | none: **the patch** | Rendering |
| 2 | The sim's damage: scatter, meters, events, a heap record each (`structures.gd`) | all in one tick (9.5 to 11.3 ms, measured, older code) | World |
| 3 | Re-bake asking: with heap records on, each fallen house is a record too | none: the mark-ask patch helps only marks whose point walk is longer than the tile list, so not a small heap | Rendering |
| 4 | The window textures uploaded whole on any change (about 0.85 MB each per 4,096 instances) | once a frame | Rendering |
| 5 | A falling building is set every frame, even while its fall has not started (up to 1 s) | none | Rendering |
| 6 | On any tick with a fall, effects walk every building (`vfx_hub.gd`, about 3,000 on medium) | once a tick | VFX |

Item 5 looks like a saving with nothing to see: skip the set until the fall's start time. Not patched.

## The camera turning in a city (Orb's report)

On a turning frame the near ground and the sim's swung line are redone. The buildings are not: turning changes no building's state, and the building refresh showed no rise on turning frames (`rotation-drops-2026-12-19.md`).

| Turning-frame work | Figure | Source |
| :-- | :-- | :-- |
| Near-ground offsets round the bodies (`keep_off`) | 2.7 to 2.9 ms on swing frames | measured after the 12-20 swing fixes (`docs/rendering/city-view-profile-2026-12-21.md`, editor build) |
| The ground's sight line | 1.4 ms | same |
| The sim's swing tick | 0.6 to 1.0 ms | measured before the grid fix (f39a51b23) |
| Effects on a turning line | 0.5 to 0.8 ms | 12-19 |

- **What the two patches do for it:** nothing on an ordinary turn. The town patch helps only when mass damage and a turn land together.
- **What would:** `keep_off` first, then the sight line (both Rendering's; its city-view page has them as item E, an A/B running). Cheaper city frames in general also help, because a turning frame that runs late then runs two sim ticks.
- **Not known:** how often Orb's build drops today. The last whole-frame turning figure (median 16.8 ms against 13.3 still, one player) is from 12-19, before the swing fixes. A build made before 12-20 night lacks them.

## For the quiet hour

The crater baseline first; then the mark-ask patch against it. Then a town blast off and on the town patch (the bench needs a staged town scene with the window upload timed), and turning frames against still ones on today's code.
