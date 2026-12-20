# The horde check in Orb's state, in two jobs (Tools, 2026-12-20)

The EP's brief, after the job was cancelled at its 45-minute limit on 03828966b. On the last green run (50592990543) the check alone took **43.4 minutes**.

`git -c core.autocrlf=false apply docs/tools/pending/horde-split/horde-split.patch` (0 CR bytes; on 5744b2123). No change to Encounter's check: it already takes `-- --only=<sections>`.

## What changes

| File | Change |
| :--- | :--- |
| `tools/horde-split.mjs` (new) | prints the sections for half `a` or `b`, read from the check's own `const SECTIONS` |
| `.github/workflows/ci.yml` | `orb-state` runs half a; new job `orb-state-horde-b` runs half b, with the same set-up steps; both in `deploy.needs` |
| `tools/ci-budgets.json` | a row for the new job; the `orb-state` row's numbers updated |

`orb-state-b` was not used for the second half: it already runs 18 to 28 minutes of its 30.

## The halves (limit 45, budget 30)

| Half | Sections | Expected on a slow runner |
| :--- | :--- | :--- |
| b | t13, t16, t22, t28, t30 | about 24 min (t30 alone is 11) |
| a | every other | about 20 min |

**A new section lands in half a by itself** (tried with Encounter's `fallen-air-row`: T36 appears in a), so none can be left out. Half a has about 10 minutes of room for the coming rows. The script exits 1 if a section it names is gone, or if it can't read the list, and the step stops there.

## Checked

check-workflows, workflow paths, workflow shell, ci-budgets and the data job (41/41) pass. The halves hold 34 sections between them, none twice. It applies with `enet-stall-ci` and `walls-ci`. In Orb's state, six short sections through `--only` with `--trial` gave 37 checks, 0 failed.

**Not run: either half whole.** This PC was too busy (20 Godot processes), so CI is the first run. The sections were written to start clean (the check's header: each starts from the data's own switches). If a half goes red only because a section needed an earlier one, that section moves to the earlier one's half.

A section's time is the gap between its `-- T` lines in the job's log. To re-balance, edit `SECOND` in the script.
