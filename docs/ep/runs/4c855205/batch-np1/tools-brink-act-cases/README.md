# brink-act-cases: self-test cases for `actBeats.toTop` in mood.json

Owner: Tools. Parked 2026-12-03 (with the review of Simulation's grant). Patch: `brink-act-cases.patch` (apply from the repo root with `git apply`). Apply **after** `docs/sim/pending/brink-act/grant-tools-brink-act.patch` (197c4ea2); window 5. Without the grant the cases fail.

Five cases in `tools/fixtures/cases.json`: accepted, `["brink"]` and an empty list; refused, the beat twice, an unknown beat, a word in place of a list.

Checked on 629e65b2 with the grant and `brink-act.patch`: `validate --self-test` all pass; with the grant taken out all five fail. No Godot was run.

## Re-checked 2026-12-19 on 92a93c18f

The patch is unchanged and applies. The validator self-test and the data job pass.
