# horde-default: World's check scripts name their mode

World & Environment, 2026-12-17. The EP asked for it after Tools' [Pile-On default lint](../../../tools/horde-default-lint.md): a match whose setup doesn't name `"horde"` is a Pile-On in Orb's state and a duel on main.

| Patch | Files | sha1 |
| :--- | :--- | :--- |
| [world-horde.patch](world-horde.patch) | 100 scripts in `sim/world/tools/`, and `tools/horde-default.json` (Tools' grant: the 100 taken out of the baseline, 203 to 103) | 4f0193488433c84b21c017787fd33151e92aa88c |

Applies with `git -c core.autocrlf=false -c core.eol=lf apply` (checked with `--check` on HEAD 007439a92; 0 CRLF). Checks and one data file of the lint's; no sim code, so the golden can't move.

## What it does

Every match the 100 scripts start says `"horde": false`. 174 lines are a one-word addition beside `"intro": false` in the setup; nine lines were made by hand where no such key was there (six in `arena_check`, one each in `hover_start_check` and `struggle_dir_check`, and `lane_check`'s bare `newMatch(S, 1)`).

**`roof_send_check` says false, not true.** It tests World's own machinery with two fighters: `roofCandidates`, `aimDown`, the flown arc. None of it depends on the match mode. The felled-body and director side of a roof send is Encounter's horde checks. On Orb's state it now plays the same duel as on main's data, so its result no longer depends on the state.

**No shared helper.** `check_base.gd` starts no match, so there was nothing to name it in once. Each script had its own setups, mostly a literal beside `"intro": false` and a few a named dictionary built from one.

## Proof

All in [results.txt](results.txt): every script run once, in three lanes at below-normal priority.

- All 100 exit 0 on main's data, each with its own verdict line at 0 failed (`craters_check` says "CRATERS CHECK: 0 failed").
- `roof_send_check` in Orb's full state: 0 failed.
- The lint after: ok, with World's 100 out of the baseline.

On main's data `"horde": false` is what a setup with no word already played, so the checks are unchanged there. They are only pinned for Orb's state.
