# The one-press report zip (UI & UX, 2026-12-02; A2 criterion 4; plan `report-zip-plan.md`)

**SAVE REPORT** on the Send feedback panel of a program on a computer saves the match record, as before, and then writes the report folder as **one zip**, with the engine's own zip writer. No Node, no outside program. The confirmation is the same line, "Report saved: {file}", now naming the zip (`orb-report-<date>-<time>.zip`); a zip that could not be made says "Could not save the report", and the match record stays.

## What is in it

`report/README.txt` (make-report's words, and Legal's sentence "Not everything private can be caught for certain, so look through the files before you send them."), and **only files the game itself writes**, by name (`known_files` in `ui/data/report_clean.json`, a mirror of `knownFiles` in `tools/report-scan.json`, the same list make-report reads, matched without case): saved matches, the two log copies (refreshed first), and on a LAN kit's game those in the `saved` folder beside the program. Never anything a person put in the folder, an older zip, a clip or a picture (RL-344).

## The rules

The same as `tools/make-report.mjs`, from the same data (`ui/data/report_clean.json` mirrors `tools/report-scan.json`; `hud_check` holds the patterns, limits, file types and file list equal):

- each copy is cleaned of folder paths, shares, network addresses, email addresses and this computer's account and PC names; file names too;
- the cleaned copies, the note and the file names inside are scanned again with the same patterns; **anything found means no zip**;
- under 9 MB in all and 4 MB a file; logs first, then the newest; a long log keeps its end; what is left out is named in the README;
- originals are copied, never changed or deleted; nothing is sent.

## Where it does not run

A headless run (a tool's, never a player's: the report logs' rule) and the browser build, which has no folder; F9 and View + RB still save only the match record, so a fight never stutters.

## Not yet

The LAN failure cards' "Save a report" (`lan-cards.md`) will call the same `UiReportZip.make` when those cards are built. A Deck's own way to the folder is the Deck sheet's.
