# first-five-small: the testers' list, the rest banner and the pack's name (UI, 2026-12-18)

From the EP's brief on `docs/ep/proposals/first-five-minutes.md` (the stand-in's walk): items 3 and 5, and the REFERENCE label (Legal RL-408). Two patches: UI's, and a grant for Tools' schema.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `first-five-small.patch` | c640796bfe1d | UI's: `ui/core/ui_data.gd`, `ui_modes.gd`, `ui_event_hub.gd`, `ui/hud/ui_hud.gd`, `ui/data/modes.json`, `terms.json`, `fighter_names.json`, their three pseudo-locale twins, `ui/tools/hud_check.gd`, `docs/ui/hud-spec.md` (new section 98) |
| `grant-tools-modes-schema.patch` | 3408859538ab | **Tools':** `tools/schemas/ui-modes.schema.json` gains `testers_first` (a string). The schema is closed, so `modes.json` fails the data job without it. Land it with, or before, the first patch |

## What a player sees
1. **The testers' list (item 3).** With `testers_package` on, the mode list is only the rows that start a match, with Pile-On first and lit (`modes.json` `testers_first`). With Pile-On off it is Against the computer and Two players. Off the package nothing changes.
2. **WAVE n CLEARED (item 5).** At the start of each rest the wave banner's place says WAVE {n} CLEARED, once, still for its 2.4 s (more than a second), a cut in and a cut out: no blink, pulse or sweep (Legal RL-410). It gives way to a body as WAVE n OF 8 does. The last wave has none (it ends the run; the result card is its own). New word: `prompt.horde_wave_cleared`, cleared by Legal.
3. **No REFERENCE (RL-408).** The pack's body reads **Opponent** anywhere, **Pack fighter** in Pile-On and **Practice dummy** in Practice, in captions, the setup card's This match list and the report's Setup line. Data: `fighter_names.json` rows `reference`, `reference_horde`, `reference_practice` (a row keyed `<id>_<mode>` is that fighter's name in that mode only). `UiData.name_mode` is set each frame by the HUD: "horde" in a Pile-On, else the start menu's chosen mode.

## Checks
- hud_check **9238 checks, 0 failed in Orb's state** (`tools/orb-state.mjs`); plain state: 9238 checks, 0 failed. text_size_check 2702, 0 failed (plain). `runs/checks.txt`.
- New rows: `_reference_name_rules` (2), `_horde_rest_banner_rules` (1), the testers' list in `_menus_a1_rules` (2, replacing one). Two older rows named REFERENCE and now say Opponent.
- Data job: all 39 `run:` steps on the patched tree and on main in a scratch tree, identical results (3 fail on both because a scratch tree has no `.git`). Pseudo-locale is current.
- Look gate: the banner is the existing wave banner with other words; the list is shorter. No still with fighters is needed; none taken. Flash: the banner does not move and does not blink; Legal says a Pile-On rest start joins the candidate's flash set.

## Not in this park
The start-focus (`start-focus`), the plate's steps, the Pile-On How to play page and "behind you" come as their own parks.
