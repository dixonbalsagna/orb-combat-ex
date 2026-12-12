# The list of modes at 1280 by 720, and a plan for the world cards (UI, 2026-12-12)

**`mode-list-fit.patch`** (UI's files, on d98e2729d): `ui/widgets/ui_menu.gd`, `ui/widgets/ui_cards.gd`, `ui/tools/hud_check.gd`, one line in `docs/ui/menus-a1.md`.
**`grant-accessibility.patch`** (Accessibility's `tools/l10n/overflow_known.json`): takes off the mode list's line. Land both together: the check fails if a fixed line stays listed.

## 1. Main menu from a match at 1280 by 720

**Cause.** From a match the list has ten rows (eight modes, Back, Quit), each at the 48 px minimum, then a two-line button hint and the version line. It was 11 px short, so the game fell back to the one-screen menu.

**Fix.** Only where the list would not fit, the version line stands at the right end of the last hint line (which is mostly empty) instead of on its own line under it. No row dropped, nothing smaller, no spacing changed. Every screen that fits today draws as before, 1280 by 800 and 1920 by 1080 included. If the two would not fit side by side, it stays as today.

Stills, 1280 by 720 (`img/`): `before-english`, `after-english`, `before-longer`, `after-longer`. From a scratch web build of the HUD demo with the Quit row shown, as a PC has it.

## 2. `UiCards.world_plan(title, rect, s) -> {"rect": Rect2}`

`_world` now uses it, so the picture is the same. Accessibility's check finds it and measures the three world cards from this patch on: no new overflows.

## Checks

- `hud_check`: **9,164 checks, 0 failed**, no script errors (33 new: `_mode_list_fit_rules`, `_world_plan_rules`). On main, 5 of the new ones fail (`runs/rows-main.txt`): the list at 1280 by 720, English and longer, and no `world_plan`.
- `text_size_check`: 2,702 checks, 0 failed.
- `overflow_check` with the grant: 39 recorded, 39 found, 0 new, 0 fixed and still listed.
