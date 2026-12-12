# capture-words: an allowed list of page words, and the retake's scenery reading (2026-12-12)

Patch `capture-words.patch` (sha1 `f2ceefa26e52184173ebb3878d14759af9bf2251`), cut on `d7d4b2d20`. Node tools and one doc line; no game file, no data, no CI line (the self-tests it changes already run in CI).

```
git apply docs/tools/pending/capture-words/capture-words.patch
```

## 1. run-pixels takes only listed page words

`flashcap`, `sky`, `planet`, `touch`, `meteor`, `tiles` (`READING_WORDS` in `tools/flash/clips.mjs`). These are what the required clips carry and what the nightly reads on. Any other word, in `--path` or in a clip's words, stops the run before a capture and is named. It replaces the four-word refusal list (`heldcam`, `scenery`, `nocam`, `nohud`), which let through anything nobody had thought of (`tier`, `power`, `peak`, a new word).

`capture-web.mjs` still takes any word, so the retake, the clip kit and experiments are unaffected. Camera's past run scripts passed a scratch word (`size=small`) through `run-pixels`; that now stops.

A self-test row holds the list to exactly what the required clips and `flash-nightly.yml` use, so a new word goes in with the clip that needs it.

## 2. The retake's scenery line

Before: `scenery alone 3.5` (the worst second anywhere in the scenery clip). Now: `scenery alone 1 in the clip's failing seconds (3.5 outside them, not this failure)`. A second counts as inside when any change in it falls in one of the failing stretches. `routes.json` has `scenery` (now the inside reading) and `sceneryOutside`. The route and the verdict are unchanged.

## Checks

Node only, in a scratch copy: held-camera self-test 57 of 57; the run-pixels, nightly-ci, nightly-seeds, nightly-windows, release-pass and flash self-tests pass; check-scripts-table `--check`, record-paths and the content screen pass. Two planted breaks each fail the self-test (`scenery` added to the list; every second counted as inside). No browser ran, so the new scenery line has not been seen from a real capture.
