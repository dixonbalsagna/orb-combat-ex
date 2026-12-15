# portrait-guide: a player's full control guide keeps its column

For the EP's brief of 14 December (Accessibility's row U3: the guide shows 6 of 9 rows at 1280 by 720, so a new player never sees Dodge). Apply **after `guide-fits`**; cut on it.

| Patch | sha1 | Owner |
| :--- | :--- | :--- |
| `guide-column.patch` | `dc62d976bc9f` | UI: `ui/core/ui_layout.gd`, `ui/hud/ui_hud.gd`, `ui/data/features.json`, `ui/tools/hud_check.gd`, `docs/ui/hud-spec.md` section 96 |

No grant needed. No new words, so no pseudo-locale change.

## What it does

While a player's own full guide is up, their column gives the guide all its room and the speaker's portrait sits inside the speech panel (as it already does when the planet map takes the column). "Up" means: the opening (the seat's first 12 seconds of play) or Control hints on Always. After the opening on Auto the guide shrinks to what matters now and the portrait docks again in the spare room. The computer's column, a friend's far PC, an empty seat, touch, Control hints off and player two's lifted guide are all as they were.

Switch: `ui/data/features.json` `guide_column` (true). False gives back exactly today's layout.

## What you see (look gate; pictures in `img/`, demo blocks, no fighters)

- `before-opening-guide.png` / `after-opening-guide.png`: 1280 by 720, the opening. Six controls become nine: Energy, Power and Dodge, sprint are there.
- `before-opening-speaking.png` / `after-opening-speaking.png`: the same moment with Grist speaking. The portrait was a large square docked under the guide; it is now a small square at the left end of the speech panel, and the panel is a little wider to hold it. The computer's portrait (Loupe) is docked as before.

It moves a face on screen, so the look is yours to judge. If Orb prefers the big face, the switch goes false.

## Numbers (`runs/`)

- `hud_check` 9,220 checks, 0 failed. `overflow_check` 39 of 39 recorded, 0 new (with `guide-fits`' grant). `text_size_check` 2,702, 0 failed.
- New rows `_guide_column_rules`: the layout at five windows and three text sizes; the HUD's flag in the opening, after it, off and on touch; every window that lost controls before loses fewer, and at the usual text size every control that matters shows at 720p, 800p and 1080p; the globe never costs a full guide a row.
- The older rules that look at the globe in the opening or at a docked portrait now run with the switch off (`_run` sets it, the new rule sets it on).
- `runs/guide-rows.txt`: controls lost, now and before, window by window (this check's own rows, which include two the shipped game does not show yet: Specials, and Brace).

## Two things the brief did not say

1. **Accessibility's "all rows at all three text sizes" does not hold on the real HUD.** Their probe marked both seats of a one-on-one as out of the match, which also removed the cards and prompt rows above the guide and gave it extra room. With the real column the guide has 9 of 9 at 1280 by 720, 800 and 1080 at Normal. At Large and Larger on a 720p window some controls (Dodge, Power, Energy) still do not fit; at 800p and 1080p Large most do. Every case is better than before; none is worse. Closing the rest needs height (the plate and the prompt row take it at Large) or a second column, which is a layout decision for you.
2. **The planet map and the guide share the column, and the guide now wins the opening.** The globe on Auto may never cost the guide a row (the EP's ruling, 2026-12-11). With the guide holding the whole column, there is no room for the globe at 1280 by 720 during the opening (or on Always at any size): it is left out, then comes back when the opening ends. At 1280 by 800 and 1920 by 1080 at Normal it is drawn Small beside the nine rows (`UiLayout.guide_rows`, so the globe takes the room the guide does not need: `runs/globe-vs-guide.txt`). **Orb said the minimap looks great, so say if you would rather the globe won the opening**: then nothing changes on a 720p window with the globe on (6 of 9 rows) and this patch gives Orb's build nothing there.

## Not done

- No real-game still (the stills are the HUD demo); the picture of the opening with the globe on at 1080p is not taken.
- The keyboard's Escape row at 720p Larger, and the Large and Larger rows above, are not closed.
- Not run in Orb's full state: CI does that.
- Older, not fixed: on small windows player one's guide has room for only 3 to 6 rows.
