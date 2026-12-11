# The planet map and "Where you flew": accessibility read (2026-12-11)

Accessibility and Localization, for the EP before Orb decides whether the map is on by default. UI's work: f482b5110 (planet map), e88c4caf8 and 0700980fb (Where you flew). Both are off on main (`planet_map`, `planet_map_over`) and on in Orb's builds.

## Verdict

**Not ready to be the default as it is.** Three things fail: the red line for players with protanopia or deuteranopia, the control list at the larger text sizes, and a flicker under Reduce motion when two people are a quarter of the planet apart. All three are UI's and small. The shape marks, the area limit, the Off choice and Reduce motion in the normal case pass.

| # | Row | Mark |
| :-- | :-- | :-- |
| 1 | The red line on land and ocean, normal colour vision | PASS |
| 2 | The same, protanopia | **FAIL** |
| 3 | The same, deuteranopia | **FAIL** (older flight) |
| 4 | The same, tritanopia | PASS |
| 5 | Color-blind mode changes the map | **FAIL** (it changes nothing) |
| 6 | Contrast at Small, Medium and Large (normal vision) | PASS |
| 7 | You and a second player told apart without colour | PASS |
| 8 | Text size steps | **FAIL** (the control list loses lines) |
| 9 | Reduce motion: the globe does not turn | PASS |
| 10 | Reduce motion: two people about a quarter turn apart | **FAIL** |
| 11 | The area limit at each size | PASS |
| 12 | The Planet map row's help line | **FAIL** (minor) |

## Rows 1 to 5: the red line

The line is one fixed red (`UiPlanetMap.TRAIL`, #f53329). The land colours are fixed too (`ui_globe_land.gd`). Neither reads Settings → Accessibility → Color-blind mode (`ui_hud.gd` `_apply_vision` recolours the fighters' colours only), so a player who sets it sees the same map.

The newest lap has a dark edge. **Older flight has none** (`ui_planet_map.gd` draws `UNDER` for the newest lap only), although `docs/ui/planet-map.md` says the line is dark-edged.

Worked out for each land colour, at the globe's middle and rim shading, with the Machado 2009 simulation at full strength:

| | Newest lap: red against its dark edge, worst land | Older flight (no edge): contrast to the land | Older flight: colour difference to the land, least (ΔE) |
| :-- | --: | :-- | --: |
| Normal | 2.8:1 (ice); 3.4 or better elsewhere | 1.0 to 3.6 | 69 |
| Protanopia | **1.9:1 (ice); 2.5 on desert and city** | 1.0 to 3.7 | **4 (plains); 7 desert, 16 forest** |
| Deuteranopia | 3.4:1 | 1.0 to 4.5 | **20 (desert)** |
| Tritanopia | 2.7:1 (ice); 3.3 or better elsewhere | 1.0 to 3.5 | 71 |

- **Normal and tritanopia pass on colour:** the red is far from every land in hue, ocean included, though by lightness alone it is weak (on the stills the older line reads a median 1.7:1).
- **Protanopia fails:** the red turns into the colour of plains, desert and forest. Older flight disappears into them; the newest lap shows only as its dark edge, 1 px a side at Small.
- **Deuteranopia fails for older flight:** a thin olive line on olive land. The newest lap holds.
- Ocean is the easiest land for all four: even under protanopia the line differs from blue (ΔE 59).

Picture: `img/planet-map/colour-vision-small-medium-large.png` (this PC): Small, Medium and Large under the four.

**Fix (UI, S):**
1. With Color-blind mode **protanopia or deuteranopia**, draw the line in a light yellow, **#ffd23f**. Worst case across every land in those two modes: 6.9:1 against its edge, 3.3:1 for the edged line against the land, ΔE 43 or more with no edge. Off and tritanopia keep Orb's red.
2. Give older flight a dark edge too (1 px). This alone does not fix protanopia.
3. Add a `hud_check` row: the line's colour follows the mode.

## Row 6: contrast at the three sizes

The colours do not change with size, and the thin line still renders at full colour at Small (measured on stills). Widths at 1280x720:

| | Disc | Newest line | Its edge, a side | Older line | Dot |
| :-- | --: | --: | --: | --: | --: |
| Small | 102 px | 2.0 px | 1.0 px | 1.0 px | 10 px |
| Medium | 144 px | 2.9 px | 1.4 px | 1.3 px | 14 px |
| Large | 177 px | 3.5 px | 1.8 px | 1.6 px | 18 px |

All three read for normal vision. The faint ring loop (1.0 to 1.4 px, the ink at 38%) is 1.2:1 to 3.1:1 and is hard to see on ice; it is a nicety today. If it is meant to be read, raise it to 60%.

## Row 7: shapes

You are a **disc**, a second person a **diamond**, a partner's call a **triangle**; all in the same ink with a dark edge, so shape alone carries it, and the three are distinct at Small on the stills. Together, they merge into the disc. Round the back, a mark is smaller and sits on the rim.

Not a fail, but worth knowing: **two people's lines are the same red**, so once they cross, only the mark at each end says whose is whose.

## Row 8: text size

The globe holds no text and does not scale with Text size, which is right. `text_size_check` passes with the map on (2738, 0 failed), and the screen sweeps at 1280x720 and 1280x800 find nothing off screen. But the map pushes the left column down, and **the control list under it loses rows** (`tools/planet_map_probe.gd`; rows that fit, against no map):

| Screen, text size | No map | Small | Medium (default) | Large |
| :-- | --: | --: | --: | --: |
| 1280x720, Normal | 5 | 7 | 5 | 4 |
| 1280x720, Large | 4 | 6 | 4 | **2** |
| 1280x720, Larger | 4 | 4 | **2** | **1** |
| 1280x800, Larger | 5 | 7 | 5 | 3 |
| 1920x1080, Larger | 4 | 6 | 4 | 2 |
| 1024x576, Large | 6 | 2 | **0** | **0** |
| 1024x576, Larger | 4 | **0** | **0** | **0** (and the button row reaches the speech lane) |

UI's page says Medium keeps as many lines as before; that holds at Normal and Large text, not at Larger on 720p, and not in a small window. If the map goes on by default, checklist rows U3 (the control list can stay up) and V1 (bigger text) are affected.

**Fix (UI, S):** when the list would get fewer rows than with no map, draw the globe a size down (Small keeps them everywhere from 720p up); where even Small costs rows, as in a 576-high window, leave the globe out. Run `hud_check`'s planet-map layout row at all three text sizes: today it runs at Normal only.

## Rows 9 and 10: Reduce motion

**It does not turn.** The globe holds still and moves in one step once you are 35 degrees from its middle (`UiPlanetMap.view`; `hud_check` covers it). Flying flat out that is about once every 4 seconds on a medium planet and every 2 on the smallest offered. The end-of-match card cuts in without sliding. The dot, the line and the ring still move, which they must.

**The fail:** with two marks (two people, or a watched match), the globe faces the middle of the pair while they are under a quarter turn apart, and faces you alone when over. The two views are 45 degrees apart, more than the 35-degree step, and there is no margin between "under" and "over". In the probe, a pair swaying one degree either side of 90 made **9 cuts in one second**. Without Reduce motion the same sways smoothly (95 degrees of travel in that second), which is restless too.

**Fix (UI, S):** keep facing the pair until they are more than 100 degrees apart, and go back only under 80; add that case to `hud_check`.

## Row 11: the area limit

The turning disc is never over 2.7% of the screen, under the 2.8% line, at every size and shape I computed (from 720x1280 to 5120x1440): Small 0.45% to 2.67%, Medium 0.88% to 2.67%, Large 1.4% to 2.69%. There is one globe in split screen too.

The two globes on the match-over card are larger (up to about 4.6% each in a 4:3 window). They do not turn; the card slides in once, and moves at most once a second, in one cut, to stand clear of fighters. I did not read it for flashing: that is Tools' and Legal's. UI's `collapse` clips read the same with the map on as off.

## Row 12: the help line

Now: "A small globe at the top left with a red line where you have flown." It names a colour some players cannot see (and the fix above changes), it does not say which mark is you, and it does not say Off also removes the end-of-match map.

**Proposed (UI; Legal to see the words):**
> "A globe at the top left that draws where you have flown. You are the dot, a second player the diamond. Off also removes it after a match."

The choices (Off, Small, Medium, Large) are clear. How to play's line, "The globe at the top left shows where you have flown.", is fine. On a touch screen Small, Medium and Large all use the same small slot, so the choice does nothing there but Off; phones are parked (ADR 0011), noted for when they are not.

## What I did and did not check

- Read the code at 01005e31a; ran on a scratch copy with both switches on: the probe, `text_size_check`, `screen_sweep` at two sizes, one web export.
- Stills through the guarded launcher (session `a11y`), 1280x720, with a **scratch-only hook** that put a made-up spiral flight and two marks on the real match's planet. They show the globe, not a real flight. Full frames show fighters and stay out of the repo.
- Colour vision is **simulated and computed**. No colour-blind person has looked at it.
- Not checked: the "Where you flew" card on screen or at the larger text sizes (read from code: it uses the same drawing, so rows 1 to 7 apply to it, and it is left out where it does not fit); a real flight; a Steam Deck; Pile-On.

## If Orb wants it on soon

Rows 2, 3, 5 (one colour change), 8 and 10 are the three fixes, all in `ui/`, about S together. I would re-read them from UI's park.
