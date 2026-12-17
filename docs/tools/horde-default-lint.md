# The Pile-On default lint (Tools, 2026-12-17)

In Orb's state `data/fight/horde.json` is enabled, so a match whose setup does not name `"horde"` is a Pile-On (`sim/core/sim.gd`, `_mSetupsA`: `setup.get("horde", SimHorde.enabled())`). It caught effects_check, b_no_beam_layouts, eleven camera checks, the split sweep and the VFX picture runs, each found only after a red run in Orb's state.

`node tools/lint-horde-default.mjs` lists the check and test scripts that start a match and never name horde. It runs in CI's `data` job, with its self-test (a planted miss, a comment that names nothing, an opt-out with and without a reason, a match started through a helper, the ratchet).

## What counts

- **A check or test script:** every tracked `*_check.gd`, `*check.gd` and `*_test.gd` outside `docs/` (the same 366 as `docs/tools/check-scripts.md`).
- **Starts a match:** its code (comments cut out) calls `newMatch(`, `new_match(`, `start_match(`, `SimReplay.recorder(` (it starts the match it records; counted from 2026-12-17, after Simulation found three recorder matches the lint passed) or `MatchJob`, or uses a helper class listed in `tools/horde-default.json` `helpers` (the four net helpers start a match for the caller).
- **Names horde:** its code has the word `horde` anywhere: a `"horde"` key in the setup, `SimHorde`, a read of horde.json. This does not prove the key is in that match's setup; it catches the scripts that never thought of it, which is every miss so far.
- **Opts out:** a comment line `# horde-default: <why>` (a reason of at least 3 characters) says the script means to follow the data's default, a Pile-On in Orb's state and a duel on main.

## The ratchet

`tools/horde-default.json` `known` is today's list (51 of 366 on 2026-12-17: 203 when the lint landed, 50 after the checks fixed since, 51 with the recorder counted). A script that misses and is not in it fails the job. A listed script that is clean now only warns: take it out with `node tools/lint-horde-default.mjs --write`. The list may only get shorter. A new check says `"horde": false` (or `true`) in its setup, or carries the opt-out comment.

## Reading it

- `--list`: every miss by owner (DIRECTORS.md's `owns:` lists, longest prefix; `ownerFallbacks` for render/ and qa/). A `*` marks a script a CI job of Orb's state runs today, which is where the trap bites at once. Scripts the CI runs only on main's data (the world job, the camera job) are not marked, but run in Orb's state the moment someone tries them there, which is how five were found.
- `--json`: the same as data.
