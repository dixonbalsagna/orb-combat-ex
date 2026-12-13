# The testers' guide against main e6109a2bc (Legal RL-398, 2026-12-13)

A screen, not legal advice. Read from the pages, the code and the data; nothing was run or seen on a screen.

## Must change now: `guide.patch`

For QA, who own `docs/qa/tester-guide/guide.md`. Apply from the repository root with `git apply docs/legal/pending/tester-guide-words/guide.patch`. sha1 `77631d8bed70`, checked with `git apply --check`.

| Why | What |
|---|---|
| A second person can join any one-player match with a button (or **T**), not only through **Two players, one PC**, and they are a tester too (RL-322) | "What to play" item 4 and the opening of "A second player" |
| **SAVE REPORT** now makes one zip of the report folder, earlier matches included | The SAVE REPORT row under "How to report" |

The note to friends, the folder words (`tools/site-tester.json`) and the sheet need no change. The AI line is already near the top of the guide and the note, after the health words, word for word.

## Only if Orb ticks Pile-On for the friends' build

The menu calls it **Pile-On**, a placeholder of three (RL-378); Orb has not picked. If the name changes, these change with it.

1. "The first two screens", item 1, first two sentences:
   > **The first screen** lists the modes. **Against the computer**, **Two players, one PC** and **Pile-On** (a working name) can be played.
2. "A second player", in the patched sentence, replace "by joining a match against the computer" with:
   > by joining a match against the computer or a Pile-On run
3. "What to play", a new item after item 4:
   > 5. **Pile-On**, if you like: eight waves of weaker fighters, on your own or with a second player. A run stops at twelve minutes.

   The old item 5 becomes item 6.
4. The candidate's flash reading (gate G4) must then include the Pile-On clips.

## Not to add

No words about playing over a home network or about network saving: a testers' package has no network in it. If that changes, it needs a new ruling first (RL-339).

## Not checked

The guide's "6 to 11 minutes" (QA's number), the Steam Deck steps, and the join by button on a built package.
