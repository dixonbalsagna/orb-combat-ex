# Desktop builds run 46842554818 (commit dccecb86)

Owner: Tools. Read 2026-12-02. Both jobs succeeded.

| What | Result |
| :--- | :--- |
| Linux forced-crash check | rows 1 to 7 ok; row 7: 9 files scanned in the game's data folder, 0 findings; 0 failed |
| Linux exported program makes sound | audio proof passed |
| Windows build, on a Windows runner | audio proof passed |
| Gameplay hash, tick 2400 | project, Linux and Windows: 8db142950aa06277 |
| UI's settings-restart check | **did not run**: its steps are not in this commit's workflow (UI's restart-program park is not landed) |
