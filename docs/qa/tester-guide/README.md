# The friends' tester guide and sheet (QA, 2026-11-30; A2 job 8; X-18, X-19, G9, G14)

For the team. **Send a friend only `guide.md` and `sheet.md`**, with Legal's note. Written from the code and the pages; nothing was run, and no step here has been done on a Steam Deck or from a testers' package. **Legal and Orb have not read these words.**

| File | What it is | From |
| :--- | :--- | :--- |
| `guide.md` | How to install, what to play, what to look for, how to report | "Your safety", the adult reply and the stop lines: `docs/legal/alpha-tester-note.md`, word for word. The AI line: the game's own (`ui/data/terms.json` `prompt.ai_line`, RL-305). Run steps: `tools/desktop-package.mjs` README text. Screens and buttons: `docs/ui/menus-a1.md`, `ui/data/`. The Deck speed test: optional, under RL-319 |
| `sheet.md` | One page of yes/no rows | Legal's rows L1 to L7 (`docs/legal/tester-sheet-legal-rows.md`) word for word; QA's rows T1 to T11 placed around the play steps (T1 to T6 serve X-18 and X-19); A1 to A4 from Accessibility (`docs/accessibility/g20-open-rows.md`); "What this build cannot do yet", Legal's four lines word for word (the fourth, "Not yet checked", names what A1 to A4 ask) (`docs/legal/tester-sheet-legal-rows.md`, RL-356), placed before the first match |

**A1 to A4** are Accessibility's four person-only rows, in the same order as its tester lines T1 to T4 (renamed so they don't clash with this sheet's T rows): A1 is checklist row C12 (one hand), A2 is V4 (Deck text), A3 is V10 (damage and stance without colour), A4 is H6 (sound off). The "cannot do yet" lines are C13 (flurries reward fast tapping), H7 (no visual beam warning), U4 (no practice mode) and the four unchecked rows (C12, V4, V10, H6); each comes off the sheet as it is fixed or checked (RL-356). Each of A1 to A4 is worded so that **Yes** is the good answer, like the rest of the sheet; Accessibility's T1 and T4 were open questions, so their words changed. Read from the data, not seen on a screen: `Settings`, `Controls`, `Remap controls`; `Text size` under `Accessibility`; the setup row `Captions`. Legal reads the words with RL-355's batch. With these rows the sheet may no longer print on one page; nobody has checked.

**L4 on a Deck** is the row a person has to prove (pause, then close from the menu, on a real Steam Deck, testers' package, built-in controls). Record it as `docs/legal/tester-paperwork-trace.md` says.

## For whoever builds the first testers' package

**Save one report from the package itself and check that the file appears** (RL-323): in a match, pause, **Send feedback**, **SAVE REPORT**, then look in the folder the pause screen names. The candidate's record should show a report file written by the package. Both Legal and QA have only read this from the code; nobody has run it in a package.

## Where QA's first findings stand (2026-11-30, after Legal's RL-321 and RL-322)

1. **Sheet row L2:** answered (RL-321). L2 and L3 are re-worded to the screens the game shows; the warning stays on the second screen. The sheet carries them word for word.
2. **QA was wrong about Send feedback.** Desktop builds do offer **SAVE REPORT** beside COPY REPORT (the button follows the save hook, set at `render/core/main.gd`; QA had read the network-only flag instead). The guide offers SAVE REPORT, above all on a Deck, and the folder words say the same, with View + RB, F9 and Save this match (1ef4f649, RL-323).
3. **The AI line:** fixed in the note (3ead707c) and in the folder words, the permission page and the tester site (1ef4f649).
4. **A Deck friend may not play a match yet** (RL-280: not until the Linux flash reading exists). The guide and sheet have a "first look" path for that; Orb says which test each friend is doing.
5. **A second player:** answered (RL-322). The guide's "A second player" carries each condition and the reply line word for word. Legal's files hold no separate friend-facing sentence, so the section is written from the ruling.
6. **Not checked:** the Steam Deck install steps and the Linux report folder on a real Deck (X-18's real pass is that check); the sheet's length in print; none of the buttons has been seen on a drawn screen by QA.
