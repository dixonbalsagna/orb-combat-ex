# The one-press report zip, written by the game (UI & UX, plan, 2026-12-02; A2 criterion 4, the EP's addendum b)

Tools' `tools/make-report.mjs` makes the zip well but needs Node.js, which a tester or a Deck does not have. The game can write it itself with Godot's own zip writer (`ZIPPacker`), with no outside program.

## The press

**SAVE REPORT** on the Send feedback panel (from the pause menu and the match-over card) of a program on a computer. The match is paused there. It does what it does today (saves this match's record, through the host's hook) and then **writes the zip** of the report folder, the new record in it.

- No new button and no new words: the confirmation stays "Report saved: {file}", now naming the zip, with the line that names the folder; a failure stays "Could not save the report".
- **F9 and View + RB are unchanged** (they save the match record in the fight; zipping there could stutter the game).
- The browser build is unchanged (no folder to write to).
- The LAN failure cards' "Save a report" (`lan-cards.md` section 7) calls the same thing, with no match record.

## What goes in

1. The game's report folder (`user://reports`): saved matches and the two log copies. The log copies are refreshed first (`UiReportLogs.copy_into`), so this run's log is current.
2. On a LAN kit's game only (`report_lan`): the `saved` folder beside the program, known names only (as make-report's list).
3. A `README.txt`, make-report's words.

Never an older zip, never a clip or picture.

## The rules: the same as make-report, from the same data

- **Cleaning:** `UiReportLogs.clean`, the game's cleaner, whose patterns already mirror `tools/report-scan.json` (`hud_check` holds them equal): folder paths, shares, addresses, email, this computer's account and PC names. File names are cleaned too.
- **The scan:** every cleaned copy is read again with the same patterns and names. **Anything still found: no zip.**
- **Limits:** under 9 MB in all and 4 MB a file (added to `ui/data/report_clean.json`, mirrored from the scan's, held equal by `hud_check`). Logs go in first, then the newest. A long log keeps its end; an over-large match file is left out and named in the README.
- **Originals** are copied, never changed or deleted. Nothing is sent anywhere.

## Files

- `ui/core/ui_report_zip.gd` (new): gather, clean, choose, scan, write. Pure parts testable with a fixture folder.
- `ui/hud/ui_hud.gd`: SAVE REPORT calls it after the hook.
- `ui/data/report_clean.json`: the two limits and the text extensions.
- `ui/tools/hud_check.gd`: fixtures holding a user folder, an address, an email, the account and PC name; the zip is reopened with `ZIPReader` and read; limits; the left-out list; "no zip" when something survives cleaning.
- A schema change for `report_clean.json` is Tools' file (grant).

## Proof planned

`hud_check`; the zip's contents unpacked in a scratch folder and read by Tools' own `tools/report-scan.mjs`; a run of the exported Windows program is not planned unless asked (the zip writer is the engine's).

## Not covered

The Deck's file manager (finding the folder there is the Deck sheet's); sending (nothing sends).
