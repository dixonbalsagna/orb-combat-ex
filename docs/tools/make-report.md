# Make my report: one press, one small zip (A-TOOLS-05)

Owner: Tools. 2026-12-01. `tools/make-report.mjs`; its check `tools/make-report-selftest.mjs` (a CI line).

## Making the folder a person gets

```
node tools/make-report.mjs --write-launcher <folder>
```

The folder holds `Make my report.cmd` (Windows: double-click), `make-my-report.sh` (Linux and a Steam Deck in desktop mode: run it), and the three files they run. It names no path of this PC or of the repository, so it works wherever it is copied. **It needs Node.js.** Without Node the scripts say so and tell the person to send the files themselves: the pause screen names the folder the saved reports go in.

## What a press does

1. Gathers **only files the game itself writes**, by name (Legal RL-344 (2)): saved matches, the two copied logs (`log-this-run.log`, `log-last-run.log`), `lan-log-*.txt` and web black boxes, from the game's own reports folder (that folder only, no folder inside it) and from the folder it is run in or any `--from` folder (two folders down). Anything else put in those folders stays where it is. The names are one list, `knownFiles` in `tools/report-scan.json`: the game's own zip mirrors it in `ui/data/report_clean.json`, as it mirrors the scan's patterns.
2. Cleans each copy: folder paths, drive paths, network addresses, email addresses, and this computer's account and machine names (the patterns of `tools/report-scan.json`). Originals are not changed.
3. Keeps within the report limits (9 MB in all, 4 MB a file): logs first, then the newest; a long log keeps its end; an over-large match file is left out and named.
4. Runs the report scan (G13) on the cleaned copies. A finding left means no zip, with the file and line, never the matched text.
5. Writes `orb-report-<time>.zip` in the folder: `report/` with the files and a README. Nothing is sent anywhere. What it prints holds file names only.

## Where the game's folder is

| System | Folder |
| :--- | :--- |
| Windows | `%APPDATA%\Godot\app_userdata\Orb Combat EX\reports` |
| Linux, Steam Deck | `~/.local/share/godot/app_userdata/Orb Combat EX/reports` (or under `XDG_DATA_HOME`) |
| macOS | `~/Library/Application Support/Godot/app_userdata/Orb Combat EX/reports` |

## Not covered

- A person with no Node.js still sends files by hand. One press inside the game that writes one zip would be the game's own work (UI; Godot has a zip writer).
- Clips are not made here; the team makes them from the files (`docs/tools/lan-report.md`).
- A Windows build run through a compatibility layer on Linux keeps its folder elsewhere; the testers get the Linux build.
- A name that is not this computer's account or machine name (a friend's name typed into a note) is not known to the tool, so it is not removed.
