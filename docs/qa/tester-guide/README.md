# The friends' tester guide and sheet (QA, 2026-11-30; A2 job 8; X-18, X-19, G9, G14)

For the team. **Send a friend only `guide.md` and `sheet.md`**, with Legal's note. Written from the code and the pages; nothing was run, and no step here has been done on a Steam Deck or from a testers' package. **Legal and Orb have not read these words.**

| File | What it is | From |
| :--- | :--- | :--- |
| `guide.md` | How to install, what to play, what to look for, how to report | "Your safety", the adult reply and the stop lines: `docs/legal/alpha-tester-note.md`, word for word. The AI line: the game's own (`ui/data/terms.json` `prompt.ai_line`, RL-305). Run steps: `tools/desktop-package.mjs` README text. Screens and buttons: `docs/ui/menus-a1.md`, `ui/data/`. The Deck speed test: optional, under RL-319 |
| `sheet.md` | One page of yes/no rows | Legal's rows L1 to L7 (`docs/legal/tester-sheet-legal-rows.md`) word for word; QA's rows T1 to T11 placed around the play steps (T1 to T6 serve X-18 and X-19) |

**L4 on a Deck** is the row a person has to prove (pause, then close from the menu, on a real Steam Deck, testers' package, built-in controls). Record it as `docs/legal/tester-paperwork-trace.md` says.

## Before these go out (QA's findings from reading, for Legal and the EP)

1. **Legal's row L2 does not match the build.** It asks whether the flashing warning was on the **first** screen. The first screen is the list of modes; the warning is on the **second** screen, after choosing a mode (`docs/ui/menus-a1.md` §1; `ui/widgets/ui_menu.gd`; the Deck bench page's correction of 2026-11-30). The sheet says "If either is No: close the game, do not play": **every friend would be told to stop.** The row is left as Legal wrote it; Legal to re-word it, or UI to put the warning on the first screen.
2. **The folder's README overstates Send feedback.** `tools/site-tester.json` and `tester-folder-notices.md` say Send feedback and Save this match "put files in a report folder". On a desktop build **Send feedback only copies text** (there is no SAVE REPORT outside a network build). Save this match is on the end screen, not the pause menu. The quickest report (View + RB, or F9) is not mentioned there.
3. **The AI line differs.** `tools/site-tester.json`, `tester-folder-notices.md` and `alpha-tester-note.md` carry the older line, without "sound, music". RL-305 asks for one change everywhere before a testers' package leaves. The game and this guide carry the newer line.
4. **A Deck friend may not play a match yet** (RL-280: not until the Linux flash reading exists). The guide and sheet have a "first look" path for that; Orb says which test each friend is doing.
5. **A second player.** The folder says the build is for one named friend, and the note says to ask Orb before showing it. The guide allows Two players, one PC only with Orb's yes and a second adult who has read the safety words. Legal to say whether that is enough, or whether the second person needs their own reply (G16).
6. **Not checked:** the Steam Deck install steps and the Linux report folder on a real Deck (X-18's real pass is that check); the sheet's length in print.
