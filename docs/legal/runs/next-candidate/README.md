# The next candidate's record folder (not yet named)

Legal, laid out 2026-11-28 (A2 job 12). **When the EP names a candidate commit, copy this folder to `docs/legal/runs/<commit8>/` and fill it.** One record per gate, as `../../outside-tester-gates.md` asks. A line stays empty until its record exists; "I think so" is empty.

Candidate commit: ______  Planet size(s): ______  Named on: ______

| # | Gate, short | Record to save or link | Who | Record | Result | Date |
|---|---|---|---|---|---|---|
| G1 | CI green | run id, in `docs/tools/runs/<sha>/` | Tools | | | |
| G2 | EP's local gate | `docs/ep/runs/<sha>/` | EP | | | |
| G3 | Packed data matches the plan | `docs/tools/runs/<sha>/pck-verify.txt` | Tools | | | |
| G4 | Flash, browser build, every mode a player can reach (RL-358) | `tools/flash/release-pass.json` and clips | Tools, Camera, VFX | | | |
| G4-L | Locked, checked by hand (only for a one-mode G4 record; RL-359) | the three lines below, filled in this file | Legal, with Tools or QA | | | |
| G5 | Flash measuring chain | self-test output | Tools | | | |
| G6 | Notice before play | testers' build record (`routes`, `verify`) | Tools | | | |
| G7 | Reduce flashing locked | testers' build record | Tools | | | |
| G8 | Orb's yes to builds | `docs/ep/approvals/desktop-test-builds.txt` | EP | | | |
| G9 | README and NOTICES words | testers' build record (`verify`) | Tools | | | |
| G10 | Nothing leaves unsent | testers' build record (`routes`) | Tools | | | |
| G11 | Bystanders never die | CI world run id | Tools | | | |
| G12 | Public repository screen | content screen run id | Tools | | | |
| G13 | Report holds no name or path | scan of a real played report | Tools | | | |
| G14 | Paperwork signed off | rows, and Legal's read of the finished page | Legal | | | |
| G15 | Report channel set up | Orb's line in `vision.md`, a Legal row | Orb, Legal | | | |
| G16 | Testers told, adult, acknowledged | Orb's private list (never here) | Orb | "kept by Orb" only | | |
| G17 | License line | `vision.md`; the in-game line | EP | | | |
| G18 | Title on the page | RL-261 | Legal | | | |
| G19 | LAN | not applicable (decision 13) | Legal | | | |
| G20 | Accessibility baseline | `docs/accessibility/runs/<sha>/` | Accessibility | | | |
| G21 | Flash, the testers' own desktop files | reading with file name and checksum | Tools, Camera, VFX | | | |
| G22 | No tester file or name | screen run id, plus one local run with the names list | Tools | | | |
| G23 | Linux program started by a person | short record (no name, no distribution) | the first Linux tester; Orb records | | | |

## G4-L: what the release check cannot see (RL-359)

Only when G4 is read in the locked mode alone. Same commit as the reading. Each line is "yes, seen" with who and how, or it is empty.

| | Line | Who | Seen (how) |
|---|---|---|---|
| a | The built README says "Reduce flashing is on and cannot be turned off in this build." and the warning screen says "Reduce flashing is on and cannot be turned off in this version." | Legal | |
| b | Nothing a person can read for this build offers or describes full effects: its README and NOTICES, the tester note, the permission page, the download page, and every screen with settings on it (start menu, match setup, Settings, pause, How to play) | Legal for the pages; Tools or QA for the screens | |
| c | Tried on the built program with a scratch data folder: no screen offers a way to turn it off; a saved settings file that says off is ignored at the next start; the developer keys do nothing. Listed with it: any other way tried. This is what was tried, not a proof that no way exists | Tools or QA | |

**Never in this folder:** a tester's name, account, report, log, clip or anything else from their PC (G22, RL-267). A second approval file, `docs/ep/approvals/restricted-itch-page.txt`, is needed before the upload (RL-272).
