# Row U3: how many of the control guide's rows show (2026-12-14, main 5df4d468e)

Headless, in a scratch copy: a fresh real HUD for every case, shipped features, Control hints Always, counted with the guide's own plan (the one it draws from). Nothing was seen on screen. Script: `docs/accessibility/tools/legend_rows_probe.gd`.

Rows shown / rows the guide has, one player:

| Window | Text size | Keyboard | Pad (Arena) | Pad (Simple) | Left out on the Arena pad |
| :-- | :-- | --: | --: | --: | :-- |
| 1280x720 | Normal | 6 / 10 | 6 / 9 | 6 / 8 | Energy (hold), Power (hold), Dodge, sprint |
| 1280x720 | Large | 4 / 10 | 4 / 9 | 4 / 8 | Guard (hold), Strike (hold to charge), Energy (hold), Power (hold), Dodge, sprint |
| 1280x720 | Larger | 4 / 10 | 4 / 9 | 4 / 8 | Guard (hold), Strike (hold to charge), Energy (hold), Power (hold), Dodge, sprint |
| 1280x800 | Normal | 8 / 10 | 8 / 9 | 8 / 8 | Dodge, sprint |
| 1280x800 | Large | 6 / 10 | 6 / 9 | 6 / 8 | Energy (hold), Power (hold), Dodge, sprint |
| 1280x800 | Larger | 5 / 10 | 5 / 9 | 5 / 8 | Strike (hold to charge), Energy (hold), Power (hold), Dodge, sprint |
| 1920x1080 | Normal | 8 / 10 | 8 / 9 | 8 / 8 | Dodge, sprint |
| 1920x1080 | Large | 6 / 10 | 6 / 9 | 6 / 8 | Energy (hold), Power (hold), Dodge, sprint |
| 1920x1080 | Larger | 4 / 10 | 4 / 9 | 4 / 8 | Guard (hold), Strike (hold to charge), Energy (hold), Power (hold), Dodge, sprint |
| 1024x576 | Normal | 3 / 10 | 3 / 9 | 3 / 8 | Big blow, Guard (hold), Strike (hold to charge), Energy (hold), Power (hold), Dodge, sprint |
| 1024x576 | Large | 6 / 10 | 6 / 9 | 6 / 8 | Energy (hold), Power (hold), Dodge, sprint |
| 1024x576 | Larger | 4 / 10 | 4 / 9 | 4 / 8 | Guard (hold), Strike (hold to charge), Energy (hold), Power (hold), Dodge, sprint |

- **Two players** (two on the keyboard, two on pads) match the pad or keyboard columns at 720p Normal: 6 rows each. In two-player Pile-On, player two's guide under the plate holds all 9; player one's holds 6.
- **The opening of a first match** (Control hints Auto, the full list) holds the same 6 at 720p Normal.
- **The planet map on** (Orb's builds) changes none of the counts above 576 high.

## Why

The column keeps room for the speaker's portrait (UI, 6bfc675c0, 2026-10-01) whether or not anyone is speaking. At 1280x720 the guide runs from y 273 to 420, the portrait's box from 428 to 572, the speech lane from 580 (`ui/core/ui_layout.gd` `_place_faces`: "the face wins down to the legend's three rows").

## What if the portrait left the column

Scratch copy only, `_place_faces` returning at once (the portrait then sits in the speech panel, as it already does when the planet map takes the column):

| Window | Text size | Keyboard | Pad (Arena) |
| :-- | :-- | --: | --: |
| 1280x720 | Normal | 10 / 10 | 9 / 9 |
| 1280x720 | Large | 10 / 10 | 9 / 9 |
| 1280x720 | Larger | 9 / 10 | 9 / 9 |
| 1280x800 | Normal | 10 / 10 | 9 / 9 |
| 1280x800 | Large | 10 / 10 | 9 / 9 |
| 1280x800 | Larger | 10 / 10 | 9 / 9 |
| 1920x1080 | Normal | 10 / 10 | 9 / 9 |
| 1920x1080 | Large | 10 / 10 | 9 / 9 |
| 1920x1080 | Larger | 10 / 10 | 9 / 9 |

The one row still missing is the keyboard's Escape at 1280x720, Larger.
