# The Pile-On default lint counts `SimReplay.recorder(` as starting a match (Tools, 2026-12-17)

Simulation found three recorder matches that passed the lint. Apply `horde-lint-recorder.patch` (checked on e5cbb9c16, 0 CR bytes). Frozen until the EP commits it.

- `tools/lint-horde-default.mjs`: the START pattern adds `SimReplay.recorder(` (the call starts the match it records). Its header says so.
- `tools/lint-horde-default-selftest.mjs`: 19 checks (was 16): a recorder match without horde is a miss, one whose setup names horde passes, a recorder call in a comment starts nothing, and a name that only contains the word starts nothing.
- `tools/horde-default.json`: `--write` ran; one script joins the baseline (50 to 51).
- `docs/tools/horde-default-lint.md`: the rule and the count.

## Newly found, by owner
Simulation & Engine (1, 0 in Orb's state): `sim/core/tools/replay_xproc_check.gd` (a recorder match with `su` that names no horde; it also reads a fresh-process hash, so it should say `"horde": false` or opt out with a reason).

## The three the brief names
`parity.gd`, `cross_check.gd` and `horde_gates.gd`: `cross_check.gd` and `horde_gates.gd` already name horde (the lint is satisfied by the word anywhere in the code), so they are not misses. `sim/core/tools/parity.gd` names it nowhere but is not a check script by the lint's list (the 366 of `docs/tools/check-scripts.md` are `*_check.gd`, `*check.gd`, `*_test.gd`), so the lint never reads it: about 15 of its recorder matches have no horde. To cover it the scan set would have to grow; I have not done that. Say the word.

Checks: lint ok (51 of 366, all in the baseline), self-test 19, check-workflows, check-scripts-table pass; content screen below.
