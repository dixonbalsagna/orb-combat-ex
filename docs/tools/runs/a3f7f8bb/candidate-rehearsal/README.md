# Candidate rehearsal on a3f7f8bb (13 December)

Tools, on the EP's brief. A dry run without the files only Orb can make: nothing published, nothing sent, no tester sees it. a3f7f8bb9 is e6109a2bc (tonight's build) plus one document; commits made after it during the rehearsal touch only `docs/`, `art/` and `prototype/`. Gates are Legal's (`docs/legal/outside-tester-gates.md`, RL-397).

## Result

No step failed. Nothing new fails against the last rehearsal (d493a7f1).

| Gate | Step | Result |
| :--- | :--- | :--- |
| G1 | CI green | **Pass** on e6109a2bc: run 49171804882, all 48 jobs. The commits above it are not pushed, and change no game file |
| G2 | EP's local gate | Not run: no `docs/ep/runs/` record for this commit (EP's step, not Orb's) |
| G3 | Package's packed data | Waits on Orb: the testers' package is refused (no recorded yes). The owner-private build of the same code passed every step, Windows and Linux; bench hash `c1d72fc8d221da02` equal in the project and the Windows program |
| G4 | Flash reading of the candidate | Not run: it is the full read after Orb has played (below) |
| G5 | Flash measuring chain | **Pass**: 104, 17 and 162 checks |
| G6 | Notice before play | Pass in code (route check ok); its record waits on a testers' package (Orb) |
| G7 | Reduce flashing locked | Pass in code (Windows and Linux programs read lock true, capture hook false, testers_package false, dev_keys false); record waits on a testers' package (Orb) |
| G8 | Orb's recorded yes | Cannot run without Orb: no `docs/ep/approvals/desktop-test-builds.txt` |
| G9 | README and NOTICES words | Cannot run without Orb: `tools/site-tester.json` is still a draft and the report-channel file is not there |
| G10 | Nothing leaves unsent | Pass in code (no `net/` in the package, no public feedback target); record waits on a testers' package (Orb) |
| G11 | Bystanders never die | **Pass**: World checks shards 1 to 5 in run 49171804882 |
| G12 | Public repository screen | **Pass**: 15,645 text files, 0 failing hits |
| G13 | Report holds no name or path | Scanner and report maker pass (12 and 22 checks). The scan itself cannot run without Orb or a testers' package: it needs a report saved from a played match |
| G14 to G16 | Paperwork, report channel, testers | Cannot run without Orb (`.private/testers/` is empty) |
| G17 to G19 | Licence line, title, LAN | **Pass** (documents unchanged) |
| G20 | Accessibility baseline | Not run: waits on Accessibility; the last full mark is older than this commit |
| G21 | Flash reading of the desktop files | Not run: waits on G4 |
| G22 | No tester file or name | **Pass** for paths and saved matches; the names half waits on Orb's list |
| G23 | Linux program started by a person | Cannot run here: needs a person on Linux |

Also passed: desktop-package self-test (248 checks), desktop-local-build (53), desktop audience (13), content screen (34), record paths (19).

## Notes

- `owner-private-build-record.txt` says "NOT on main". That is my scratch copy's old `main` pointer, not the commit: a3f7f8bb9 is on main. It is not pushed.
- The bench hash differs from tonight's build (`a59505048f38b03e`) because that build has the trial switches on. The Orb-state copy of a3f7f8bb9 that tonight's read uses gives `a59505048f38b03e`, so it is the same game as tonight's build.
- The testers' package stops at its first missing thing. After Orb's yes, expect the draft words next, then the empty channel line.
- The built packages were kept in scratch only.

## Tonight's full read, prepared and not started

`tools/flash/safety-read.mjs` (parked: `docs/tools/pending/safety-read/`). Reading, pass or fail and owner for the 42 main clips and the 8 Pile-On clips; one capture at a time, below normal; stops and carries on; the page is rewritten after every clip.
