# globe-a11y: Accessibility's four planet-map fixes (UI, 2026-12-11)

For `docs/accessibility/planet-map-read.md`. Patch: `globe-a11y.patch`, against `8d8bf6193` (tested on `20e41ead5`; nothing under `ui/` changed between), `ui/`, `docs/ui/` and the pseudo-locale only. No schema change, no sim change. `planet_map` and `planet_map_over` stay off on main.

After applying, regenerate the strings list (left out of the patch because it renumbers):

```
python ui/tools/strings_inventory.py > docs/ui/strings.md
```

## What changed

| Read's row | Change |
| :-- | :-- |
| 2, 3, 5: the red line | Under Color-blind mode protan or deutan the line is `#ffd23f`; Off and tritan keep the red. Older flight has a 1 px dark edge a side |
| 8: text size | **At the default size (Medium):** drawn Small when the control list would hold fewer rows than with no map, and left out where even Small would. Only while Control hints is not Off. **A picked Small or Large is drawn as picked** (EP) |
| 10: two marks | The pair is faced until 100 degrees apart, and again only under 80 |
| 12: help line | Legal RL-394's words. "Off also hides the map after a match." is added only while `planet_map_over` is on (term `prompt.over_map_off`) |
| Where you flew, larger text | A gap found and fixed: in a one-player match at Larger text on 720p the join line held the facts card low and the map did not show. The join line and facts now move up under the right-hand plate together |

## What a player will see differently

- At Larger text on 720p the default Medium draws as Small. In a 1024x576 window at Large or Larger text it is left out. With Control hints Off, Medium is always drawn.
- A picked Large costs the control list one to three rows from 720p up (1280x720: four of five at Normal, **one of four at Larger**). In a 1024x576 window a picked Small or Large can leave it none at bigger text.
- In a window under 600 high at bigger text, a disc that would push the button row onto the speech panel is trimmed a little (before this patch it overlapped).
- The 100/80 margin applies with and without Reduce motion (without it, the same sway turned the globe 95 degrees in a second; now 1).

## Checks (logs in `runs/`)

- `hud_check`, `text_size_check` (as main, and with both map switches on), data validation, pseudo-locale, content screen.
- New `hud_check` rows: the line's colour follows the mode; at the default size the list keeps its rows at 8 screens, 3 text sizes, both sides, and a picked Small or Large is drawn as picked; only a window under 600 high trims a disc; the layout rows now run at all three text sizes; the quarter-turn sway; the help line with each switch; Where you flew at all three text sizes, with and without the join line. A deliberately broken copy fails them (count in `runs/checks.txt`).
- Accessibility's probe (`runs/a11y-probe.txt`): the default (Medium) loses no row at any screen or text size; Large does at some, by the ruling; 0 cuts in the sway.
- Not re-run: determinism (display only), the flash clips (the turning disc is the same size or smaller).

## Stills (`stills/`)

Demo build with placeholder figures cropped out; the demo's globe has no land, so the colour on land is Accessibility's computed figures, not a picture.
