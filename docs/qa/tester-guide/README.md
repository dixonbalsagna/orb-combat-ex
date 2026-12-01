# The friends' tester guide and sheet (QA, 2026-11-30; A2 job 8; X-18, X-19, G9, G14)

For the team. **Send a friend only `guide.md` and `sheet.md`**, with Legal's note. Written from the code and the pages; nothing was run, and no step here has been done on a Steam Deck or from a testers' package. **Legal and Orb have not read these words.**

| File | What it is | From |
| :--- | :--- | :--- |
| `guide.md` | How to install, what to play, what to look for, how to report | "Your safety", the adult reply and the stop lines: `docs/legal/alpha-tester-note.md`, word for word. The AI line: the game's own (`ui/data/terms.json` `prompt.ai_line`, RL-305). Run steps: `tools/desktop-package.mjs` README text. Screens and buttons: `docs/ui/menus-a1.md`, `ui/data/`. The Deck speed test: optional, under RL-319 |
| `sheet.md` | One page of yes/no rows | Legal's rows L1 to L7 (`docs/legal/tester-sheet-legal-rows.md`) word for word; QA's rows T1 to T11 placed around the play steps (T1 to T6 serve X-18 and X-19) |

**L4 on a Deck** is the row a person has to prove (pause, then close from the menu, on a real Steam Deck, testers' package, built-in controls). Record it as `docs/legal/tester-paperwork-trace.md` says.

## Where QA's first findings stand (2026-11-30, after Legal's RL-321 and RL-322)

1. **Sheet row L2:** answered (RL-321). L2 and L3 are re-worded to the screens the game shows; the warning stays on the second screen. The sheet carries them word for word.
2. **QA was wrong about Send feedback.** Desktop builds do offer **SAVE REPORT** beside COPY REPORT (the button follows the save hook, set at `render/core/main.gd`; QA had read the network-only flag instead). The guide now offers SAVE REPORT, above all on a Deck. Still true of the folder words (`tools/site-tester.json`, `tester-folder-notices.md`): they do not mention the quickest report, View + RB or F9, and Save this match is on the end screen, not the pause menu.
3. **The AI line:** the note now carries "sound, music" (3ead707c). `tools/site-tester.json`, `tester-folder-notices.md` and `permission-page.md` still carry the older line (RL-305 asks for one change everywhere before a testers' package leaves).
4. **A Deck friend may not play a match yet** (RL-280: not until the Linux flash reading exists). The guide and sheet have a "first look" path for that; Orb says which test each friend is doing.
5. **A second player:** answered (RL-322). The guide's "A second player" carries each condition and the reply line word for word. Legal's files hold no separate friend-facing sentence, so the section is written from the ruling.
6. **Not checked:** the Steam Deck install steps and the Linux report folder on a real Deck (X-18's real pass is that check); the sheet's length in print; none of the buttons has been seen on a drawn screen by QA.
