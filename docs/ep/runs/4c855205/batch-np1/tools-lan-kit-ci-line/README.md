# lan-kit-ci-line: CI runs Netcode's LAN-folder words self-test

Owner: Tools. Parked 2026-12-01. Patch: `lan-kit-ci-line.patch` (apply from the repo root with `git apply`, **after** `docs/net/pending/lan-kit-readme/lan-kit-readme.patch`, and land them together: the command does not exist without it).

`.github/workflows/ci.yml`, the data job, after the make-report self-test: `node net/tools/lan_kit.mjs --self-test`.

Checked on a scratch copy of main with both applied: the self-test 6 checks, 0 failed; `check-workflows` ok (18 files); `ci-budgets-check` ok; `check-scripts-table --check` 54 of 54 unchanged (no new `.gd` script); content screen 0.

Not proven: it has not run on the Linux runner.

## Re-checked 2026-12-19 on 92a93c18f

**Re-cut; this replaces the patch above.** `lan-kit-readme` has landed, so it lands alone. The self-test passes here (6 checks), with check-workflows, workflow paths, workflow shell, ci-budgets and the data job (42 of 42). Not run on the Linux runner.
