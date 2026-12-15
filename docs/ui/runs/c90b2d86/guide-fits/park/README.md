# guide-fits: player two's control guide stays inside its panel

| Patch | sha1 | Owner |
| :--- | :--- | :--- |
| `guide-fits.patch` | `160d0134150e` | UI |
| `grant-l10n-overflow-check.patch` | `318c89c68a7e` | Tools / Localization: `tools/l10n/overflow_check.gd` now measures the control guides |

Apply both together: the new check case fails without the fix. Cut at `40c31e218`; applies on `35e32c600`.

## Why no check saw it

- `overflow_check` never measured the control guide (its own last lines said so).
- `hud_check` measured player two's two-column guide only at 1280 by 720 and larger. The fault starts below that in English.

## The fault

Player two's guide in two-player Pile-On lies in two columns under the plate, and was given 1.6 columns across (304 pixels at 960 by 540). Its words need about 380, 440 in the longer test language. The words ran off the screen; "Specials" by 74 pixels.

## The fix

- The guide may take up to 55% of the screen's width. The box is still only as wide as its words.
- The glyph column is no longer squeezed by that cap, so a long chord no longer crowds the words.
- On a narrow window where it would reach under the "last wave" banner, that column starts just below it (1 pixel at 1024 by 576; more at a large Text size).
- A one-column guide wraps a row whose words would run past the column. English rows all fit, so nothing changes there; the longer test language overran at 1280 by 720.

## Checks

`hud_check` 9,216 checks, 0 failed; `overflow_check` 39 of 39 recorded, 0 new; `text_size_check` 2,702, 0 failed. On main's code with the new checks: 1 `hud_check` row and 12 overflows fail (`runs/on-main.txt`). Nothing added to the known list.

## Not done

- **Not run in Orb's full state** (CI runs `hud_check` that way): the EP asked for no further runs while Orb tests co-op.
- **Still** (taken 14 December, asked for by the EP): `img/pile-on-two-960x540.png`, two-player Pile-On at 960 by 540, player two's guide in two columns, ten controls, every word on the screen. The 3D world is switched off in the picture so no fighter shows; the guide's "stay up behind a body" cut was switched off for it. Player one's guide there shows 3 rows (the older issue below).
- Seen, older, not fixed: on a window under 720 high with a larger Text size, the cards and prompts under player two's guide reach into the speech lane.
- Seen, older, not fixed: on small windows the one-column guide has height for only 3 to 6 of its 11 rows.
