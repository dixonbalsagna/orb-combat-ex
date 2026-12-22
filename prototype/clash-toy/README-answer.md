# Clash Toy, second page: the answer

Made with AI assistance (Claude). A prototype for the team; not for a public page.

This page has bright moving beams and a burst at the end of each clash. If flashing or moving light bothers you, do not use it.

It stays a file. It is never hosted and never linked from a public page (Legal, RL-468).

`answer.html` is a second page beside the Clash Toy (`index.html`). The first page is about the struggle once two beams have met. This one is about getting a struggle started: their beam comes at you, and you answer with your own. Orb, 21 December: "beam struggles are pretty rare in the current version just because of the timing".

Open `answer.html` by double-click. It loads nothing and sends nothing. Keyboard only.

## What you press

- **Start a try**, or **R**: the other fighter waits a moment, charges, then fires.
- **Hold Space** to answer. Your beam leaves your hands a fifth of a second later if you kept holding.
- A hold from before they start to charge doesn't count. Let go and wait for them.

## The two timings

- **Today's timing.** Your beam has to leave your hands while theirs is still on its way or still pouring over you.
- **New: the catch.** While you hold an answer, their beam stops at your hands and waits there until yours leaves. You still take what it deals while it waits.

Each try is scored both ways from the same press, so the count under the picture compares them fairly whichever one the picture is showing. The strip along the bottom shows how long a push still meets, for each.

## Where the numbers come from

Whether a push meets is not the toy's guess. It is read from Encounter's measured grid of 21 December (`docs/director/pending/b2-answers/README.md`, open air): the latest push, in ticks after the other fighter's fire, that still meets, for each beam stage and distance. The check compares the page's grid with that page cell by cell while it is in the repository.

The toy's own guesses are marked on the page: how long they charge, the fifth of a second before your beam leaves, and the picture between your push and the meeting.

## The switches

- **Their beam:** quick, charged or fully charged (stages 1 to 3).
- **How far apart:** close, middle or far (10, 30 or 50 body heights).
- **Mix it up:** a different beam and distance each try.
- **Mid-swing:** you are in the middle of a blow when they fire, so your answer waits for it to end. This is the toy's stand-in for being busy in a real fight, not a rule from the game.
- **The strip:** shown while you play, or only after each try.
- **Sound.**

## What it leaves out

- Aiming. The beams fly straight at each other. In the game a beam fired back within 15 degrees is set exactly head-on by the new rule.
- The struggle itself. That is the first page.
- The computer's side: how often it answers your beam.
- A controller.

## Checking it

    node prototype/clash-toy/check-answer.mjs

It runs the page's own sums with no browser.
