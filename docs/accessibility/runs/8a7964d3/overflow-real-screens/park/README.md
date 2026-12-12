# overflow-real-screens: the layout check asks the screens the game shows (Accessibility, 2026-12-12)

## Apply

After UI's `wound-card-fit.patch` and its grant (or once they have landed):

```
git apply docs/accessibility/pending/overflow-real-screens/overflow-real-screens.patch
```

Two files, both mine: `tools/l10n/overflow_check.gd` and `tools/l10n/overflow_known.json`. The CI step is already in place and does not change. It takes about 16 s here.

## What changed (the brief's 1 to 5)

| # | Now |
| :-- | :-- |
| 1 | A real HUD is sized to each case and asked `menu_plan()`: the mode list, the setup page (one and two players, at boot and from a match, keyboard and pad) and the Quit question, with `menus_rail` as shipped. A Rail page that does not fit is a failure of its own (`..., rail`), whatever the game falls back to; the fallback is checked as well |
| 2 | `pause_menu_plan()` with the match facts and the join line, the new-match and quit questions, and the match-over card (one player, two, nobody won) |
| 3 | `howto_plan()` for a keyboard player (one, or two sharing), a pad and touch, all pages and the first run's |
| 4 | The three world cards are no longer measured as side cards, so the false `THE PLANET RETURNS` line is gone. **They are now not measured at all:** `UiCards` offers no plan for them (below) |
| 5 | RATTLED's region line, for each fighter's full list of regions, through `UiCards.plan` |

Also, to keep the rule of no copied layouts: wound-card titles are asked of `UiCards.plan`, and banners of `UiCenter.banner_box` (on screen and clear of the two plates), in place of two rules of my own. Loading gets the case's real density. The check keeps its own preferences file, and fails if the HUD does not take the screen size or open the menu it asked for.

## The list: 40 lines

| | English | Longer text only |
| :-- | --: | --: |
| **Computer** (1280x720, 1280x800, 1920x1080, 1024x576) | **1** | **0** |
| Phone shapes | 20 | 19 |

The lines themselves are at the foot of `runs/results.txt` and in `tools/l10n/overflow_known.json`.

### Computer

| Line | What a player sees |
| :-- | :-- |
| `start menu, mode list, rail \| 1280x720 \| english` | **At 1280x720, choosing Main menu during a match shows the old one-screen menu, not the list of modes.** With the extra Back row and the version line, the list does not fit; the game notices and falls back, so nothing is cut off. At boot, after a match, and at 1280x800 and 1920x1080 the list shows. |

### Phone shapes (parked, ADR 0011)

| Lines | What |
| --: | :-- |
| 16 English | At 2400x1080 and 2532x1170 (sideways phone, not touching the screen): the Rail holds none of the mode list, setup page, pause menu or match-over card, and the old layouts show instead |
| 4 English | The start menu does not fit at 360x640 |
| 12 longer | How to play at 2532x1170 and 360x640 |
| 4 longer | The pause menu at 390x844 and 360x640 |
| 3 longer | Wound cards ARMOUR OPEN: CHEST and CORE: OVERHEATED at 390x844 and 360x640 |

## Needed from UI

1. **A plan for the world cards** (FOLD FLICKERS, THE FOLD, THE PLANET RETURNS), used by `_world` itself so the two cannot drift. The check already looks for it and measures them the day it exists (tried with a scratch stand-in):
   `static func world_plan(title: String, rect: Rect2, s: float) -> Dictionary` in `ui_cards.gd`, returning `{"rect": Rect2}`, the card as drawn; `rect` is `lay.world_card`.
2. The computer line above: the mode list at 1280x720, mid-match.

## A correction to what I told the EP

I said the setup page could fail to fit while the game kept the Rail. The HUD checks both pages before it uses them (`_menu_modes_on`) and falls back to the one-screen menu. It could still happen if a page stopped fitting after the menu opened (switching to two players); that is measured now, and does not happen at computer sizes.

## Still not measured

- Larger text in the longer language: the check runs at Normal size only.
- The browser build on a computer: its first screen has a Not now row, and a scaled display gives it a density the cases do not include.
- LAN screens, the Remap screen, the nameplates, the control legend, the prompt row, the How to play stances table.
- Settings, the notice, feedback, the join line, loading and "turn your phone" are asked directly, not through the HUD (Settings still with a short, made-up set of options).
- Nothing here was seen on screen: "does not fit" is what the widgets' own plans say.

## Checks

`runs/results.txt`: 40 recorded, 40 found, 0 failed on a fresh copy with all three patches. Controls: four longer strings give 172 new lines, among them How to play, the match-over card, the quit question and RATTLED at 1280x720; reopening the menu without closing it first fails the check; a world plan six times too wide gives 24. One Godot process at a time, below normal; no quiet window was opened.
