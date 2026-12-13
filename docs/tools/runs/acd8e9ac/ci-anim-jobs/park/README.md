# ci-anim-jobs: anim_check's push set on every push, the whole check nightly in five parts (2026-12-12)

Patch `ci-anim-jobs.patch` (sha1 `fb4aef0a225772001e9b497c684631f659d87c9c`), cut on `acd8e9ac3`. CI and Tools files only. Lines from `docs/animation/runs/d7d4b2d2/anim-parts/park/README.md`.

```
git apply docs/tools/pending/ci-anim-jobs/ci-anim-jobs.patch
```

## Every push: a new job, `orb-state-anim`

`--parts-selftest`, then `--set=push`, in Orb's state, both through `gate.mjs --verdict`; the deploy waits for it. Limit 30, budget 20, about 14 expected.

A job of its own because there is no room in the two named: `orb-state-c` and `orb-state` each ran 19 minutes of 30 on run 49039741222 (`orb-state` has run 23), and the set is about 12 more.

## Nightly: five jobs side by side

`orb-nightly.yml` now runs `--part=i/5` for i = 1 to 5, `fail-fast` off, a 30-minute limit each, through `gate.mjs --verdict`. It replaces the one whole run with its 90-minute limit, and gates nothing. **If a part passes 20 minutes, go to six** (the matrix and the `/5`).

## Checks

Workflow lint, paths and shell, ci-budgets, the scripts table and the content screen pass. `gate.mjs --verdict` passes `ANIM PARTS: 0 failed`, `ANIM CHECK SET PUSH: 0 failed` and `ANIM CHECK PART 2 OF 5: 0 failed`, and fails a part with 3 failed and a run with no verdict line. Node only: **no job has run**; every time is Animation's seconds on their PC, doubled.
