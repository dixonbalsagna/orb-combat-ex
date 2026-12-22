# turnstile-ci: CI runs the turnstile's self-test (Tools, 2026-12-22)

Patch: `turnstile-ci.patch` (sha1 f4761516), one step in `ci.yml`'s `flash-selftests` job, after the launcher guard. Applies on 0783d710b.

**It has never run on Linux**, so push it to a `proof/` branch first and take it to main only when that job is green. If it is red there, send me the failing rows. Locally about 2 minutes on top of the job's 7.8 (budget 20).

Checked here: the three workflow lints and the budget check.
