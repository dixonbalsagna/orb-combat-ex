# orb-state-rows: `hud_check` passes in Orb's full state

`orb-state-rows.patch`, sha1 `7cd552658a7b`: `ui/tools/hud_check.gd` only. Applies on `13f4154b9` alone, or after `end-from-state` and `pile-on-players`.

## Result (with `end-from-state`, `pile-on-players` and the Difficulty word applied)

| State | `hud_check` | Record |
| :--- | :--- | :--- |
| Orb's full state (`tools/orb-state.mjs`) | 9,209 checks, **0 failed** (28 failed before) | `runs/orb-state.txt` |
| Main's data | 9,209 checks, 0 failed | `runs/main-data.txt` |

## The CI line

Tools has it ready: `docs/tools/pending/orb-state-d/hud-step.patch`. It needs this patch first. About 8 minutes on Orb's PC; the check has never run on Linux.

## What was wrong: no real fault for Orb

All 28 rows relied on the data's own state. Each now sets its switch and puts back what was there.

| Class | Rows | Now |
| :--- | ---: | :--- |
| A match with no mode named plays a Pile-On where both seats stand still (rename, captions, planet map feed, bridge) | 6 | the setup names `"horde": false` |
| Beam trial on (tug, minimal HUD, struggle teach) | 8 | the override is off for those rows |
| The Target tap row is listed, so the settings keys and pad land one row early | 7 | `target_tap_live` off for those rows |
| Planet map and flight map on | 5 | both off where a row starts from none |
| Music on | 1 | the override is off |
| Pile-On offered in the mode list | 1 | the override is off |

Four rows that asserted a switch "ships off" now assert that it reads off when set off; that main's data holds the off value is `tools/trial-switches.mjs --check`'s.
