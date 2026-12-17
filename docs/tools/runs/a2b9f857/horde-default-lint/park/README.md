# The Pile-On default lint (Tools, 2026-12-17)

Parked, frozen once reported. Made on 649279c16. The EP's brief: the Pile-On default trap (in Orb's state `data/fight/horde.json` is on, so a match whose setup does not name `"horde"` is a Pile-On; `sim/core/sim.gd` `_mSetupsA`) has bitten five times.

`horde-default-lint.patch` adds, all new except 5 lines in `ci.yml`:

| File | What |
| :--- | :--- |
| `tools/lint-horde-default.mjs` | the lint: `--list` by owner, `--json`, `--write` (shrinks the baseline), and the check |
| `tools/lint-horde-default-selftest.mjs` | 16 checks, with a planted miss |
| `tools/horde-default.json` | the helper classes, the owner fallbacks and the baseline `known` (203 scripts) |
| `docs/tools/horde-default-lint.md` | what counts, the ratchet |
| `.github/workflows/ci.yml` | two steps in the `data` job, after the check-scripts table: the self-test and the lint |

`list-by-owner.txt` is the list for the EP: 203 of the 366 check and test scripts start a match and never name horde, grouped by owner (DIRECTORS.md's `owns:` lists), a `*` on the 4 a CI job of Orb's state runs today.

**What it counts.** A script starts a match when its code (comments cut out) calls `newMatch(`, `new_match(`, `start_match(` or `MatchJob`, or uses a net helper class (`NetLoopback`, `NetLan`, `NetDesync`, `NetStraight`). It names horde when its code has the word `horde`. An opt-out is a comment line `# horde-default: <why>` with a reason. A comment that merely mentions horde names nothing.

**The ratchet.** A script that misses and is not in `known` fails the job; a listed script that is clean now only warns, and `--write` takes it out. New checks say `"horde": false` or `true` in their setup, or carry the opt-out.

**Limits, said plainly.**
- It reads the word in the file, not the key in that match's setup: a script that names horde for one match and not another passes. It finds the scripts that never thought of it.
- A match started through a helper outside the list (or through Encounter's runner or the world list) is seen only if the script itself calls one of the starters.
- Most of the 203 are only a trap in Orb's state: World's 100 world checks run on main's data in CI. The `*` marks the ones CI runs in Orb's state now; the rest bite when someone runs them there.

**Checked.** Self-test 16 of 16. Removing one entry from `known` makes the lint exit 1 and name the script. On the baseline it exits 0. `check-workflows`, `check-workflow-shell`, `validate.js` (0 errors), `ci-budgets-check`, `check-scripts-table --check` (0 unreviewed) pass with it. The patch applies to the shared tree as it is now. 0 CR bytes. Not run: CI.

    git -c core.autocrlf=false apply docs/tools/pending/horde-default-lint/horde-default-lint.patch
