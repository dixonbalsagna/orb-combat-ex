# The same buttons in every mode

`tools/pad-modes-check.mjs` presses every button and chord on a scripted pad, headless, in each fight mode, close and far, and compares what comes back. (EP, 2026-12-26, alpha brief point G.)

Modes pressed: one on one (player one; the same rules as against the computer), two players on one PC (player two), Pile-On alone, Pile-On with a friend (player two). Network play uses the same hub and sim and is not pressed. Practice is not built yet.

It fails on:

- a press that does something else in one mode than in the mode it should be like, and the difference is not in the list;
- a listed difference that is gone, or changed;
- a press that does nothing and says nothing, unless the list says that is meant;
- a refusal with no reason, or a press the pad is told "no answer" to (unless listed as a known fault; a mended fault must leave the list).

Each run swallows one press itself and fails if it does not notice.

The list is `tools/pad-modes.json`: the presses (`rows`), `differs`, `silent` and `faults`, each with a `why`. It started from `docs/ep/proposals/controller-map.md`; Combat's button table takes its place later.

## Running it

It reads the pad as Orb plays it, so it needs a copy in Orb's state:

```
node tools/orb-state.mjs <copy>
<engine> --headless --path <copy> --import
node <copy>/tools/pad-modes-check.mjs
```

`--print` shows what every press did in every mode. `--self-test` checks the judge alone. CI runs it in the job "Orb's full state 7" (Orb's state), and the self-test in the data job.

## What the words mean

A press is read by what it asks for, not by whether the blow lands or whether the fighter flies in first: both depend on where the other fighter stands, which a crowd decides.
