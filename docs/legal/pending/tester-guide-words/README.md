# The testers' guide against main e6109a2bc (Legal RL-398, 2026-12-13)

A screen, not legal advice. Read from the pages, the code and the data; nothing was run or seen on a screen.

## Done: `guide.patch` is replaced, do not apply it

QA put the changes into the guide (bd5ca5d92), with the join keys corrected: **T** is a developer key and does nothing in a friends' build. The guide's own words stand. `guide.patch` is kept only as a record. Legal is satisfied with the guide's sentence (RL-398).

The note to friends, the folder words (`tools/site-tester.json`) and the sheet need no change.

## Only if Orb ticks Pile-On for the friends' build

The menu calls it **Pile-On**, a placeholder of three (RL-378); Orb has not picked. If the name changes, these change with it.

1. "The first two screens", item 1, first two sentences:
   > **The first screen** lists the modes. **Against the computer**, **Two players, one PC** and **Pile-On** (a working name) can be played.
2. "A second player", in the guide's sentence, replace "by joining a match against the computer" with:
   > by joining a match against the computer or a Pile-On run
3. "What to play", a new item after item 4:
   > 5. **Pile-On**, if you like: eight waves of weaker fighters, on your own or with a second player. A run stops at twelve minutes.

   The old item 5 becomes item 6.
4. The candidate's flash reading (gate G4) must then include the Pile-On clips.

## The tester sheet when the guide goes Pile-On first (RL-409)

Change these two together with QA's `tester-guide-pile-on-first` patch, and only then; if Pile-On is not in the package, leave the sheet alone.

- **L2** (Legal's, in `docs/qa/tester-guide/sheet.md` and `docs/legal/tester-sheet-legal-rows.md`): "I chose **Pile-On** and, before any fight had been shown, read a flashing warning that says Reduce flashing cannot be turned off. (Do not choose **I understand, start** yet.)"
- **L3** stays as it is: it names no mode.
- **T3** (QA's row): "I chose **Pile-On**, saw the flashing warning, chose **I understand, start**, and a run began." (QA's call.)
- With UI's start focus, QA's `guide-start-focus.patch` replaces the RL-409 "up once from the top, never twice" sentence (RL-411 words the first-look and step-2 lines); sheet L2 and T3 stay as above.

## Not to add

No words about playing over a home network or about network saving: a testers' package has no network in it. If that changes, it needs a new ruling first (RL-339).

## Not checked

The guide's "6 to 11 minutes" (QA's number), the Steam Deck steps, and the join by button on a built package.
