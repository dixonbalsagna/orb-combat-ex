# Park: ui-followups (UI & UX, 2026-12-11)

Four things: the match-over flight card stands off fighters, the stale How to play page, the d-pad on the small-window start menu, and fresh stills.

## Apply, in this order

```
git apply docs/ui/pending/ui-followups/1-card-aside.patch
git apply docs/ui/pending/ui-followups/2-howto-reading.patch docs/ui/pending/ui-followups/2-howto-schema-grant.patch
git apply docs/ui/pending/ui-followups/3-dpad-fallback.patch
python ui/tools/strings_inventory.py > docs/ui/strings.md
```

Write `strings.md` with LF line endings. **`2-howto-schema-grant.patch` is Tools' file** (`tools/schemas/ui-howto.schema.json`, two new keys); the page patch fails `validate.js` without it.

Built on main `e9d0a8739`; all apply on `db533e3c0`.

## What each does

| Patch | Change |
| :--- | :--- |
| **1 card aside** | With a body under it, "Where you flew" moves in one cut (lower, or beside the rail, then smaller), stays there, and changes at most once a second. With no clear place it is not drawn. The switch is still off |
| **2 page** | "Reading the fight" now describes the minimal screen: no ring flash, no finishing-move rings, no damage box, no planet strip. A line for the globe shows only with the planet map. The fuller HUD keeps the old lines |
| **3 d-pad** | The one-screen start menu draws the Computer row and the Player 2 row together, the unused one dimmed and not a control, so Left or Right on Players moves nothing. The rows the pad walks are unchanged. Touch keeps one row |

## New words (for Legal)

- "When part of a body is hurt more, a card at the side says which."
- "Against a finishing move: guard a launch, dodge a close-up attack, press to answer a beam."
- "Pause to see the damage done to the world."
- "The planet is round: fly one way far enough and you are back."
- "The globe at the top left shows where you have flown."

## Checks (all three applied)

| Check | Result |
| :--- | :--- |
| `hud_check` | 9032 checks, 0 failed, no script errors |
| `text_size_check` | 2702, 0 failed |
| Package self-test | 248 ok |
| `determinism.gd -- --intro --seeds=2 --ticks=900` | passed |
| `validate.js` (with the grant), `--self-test` | 0 errors; 10522 of 10522 |
| `content-screen`, `pseudo --check` | exit 0; current |

One older check changed: the start-menu geometry rule asked every drawn item to answer a press. It now expects the dimmed row to answer none.

## Stills (`runs/`)

Menu screens only, none with fighters. From the HUD demo's web build, not the game: 1280 by 800, plus the small-window menu at 1024 by 576. `fallback-rail-2p` was taken with the mode list switched off in a scratch copy, to reach that form. Stills of pause, match over, Settings and How to play show the demo's stand-in figures and are not in the repo.

## Seen in the stills, not fixed

- **Settings:** the tabs and the close cross sit on top of the two name plates behind them.
- **How to play** still says "Watch your rival: his stance and his finishing move." The wording assumes every rival is a man.
- The sweep's `menu-single-card` state now shows the mode list, not the single card.
