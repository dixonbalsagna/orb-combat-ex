# The deploy waits for every CI job, and the lint says so (Tools, 2026-12-15)

Parked. Made on 3e1c05723. `guard.patch`: `tools/check-workflows.mjs`, its self-test, and a comment in `ci.yml`. No new CI step: CI and the workflow lint already run both.

**Rule.** In a workflow with a job called `deploy`, every other job is in that job's own `needs`. A job left out on purpose is written inside the deploy job:

    # not-waited-for <job>: <reason>

A line that names no job, names a job `needs` already holds, or gives no reason is a problem too.

**Excused today:** `flash-cases` only. `flash` needs it and is waited for, so a red set skips `flash` and then the deploy.

**Self-test** (34 checks, was 28): a planted miss is named at the deploy job; a written excuse passes; each bad excuse is refused; an excuse outside the deploy job does not count; and on the real `ci.yml`, `sim` taken out of `needs` is found. The older `needs` rows renamed their fixture job from `deploy` to `publish`, because they list only some jobs.

**Checked.** On the `ci.yml` of 25b2ed270 the lint names `orb-state-e`, `net-7`, `net-8` (the three that were missing) and `flash-cases`. It passes on 3e1c05723 with the patch.

**Limit.** It reads `needs` only. A deploy `if:` with `always()` would still publish after a red job; the file has none.
