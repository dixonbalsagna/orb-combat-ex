# check-reasons: Encounter's seven checks that CI leaves out, with why

Tools, 2026-12-12. Cut on `8e1433514`. `git apply --check` is clean. sha1 of the patch: `4e2a284286d12dbea34573db127d5e0883f2e67a`.

`tools/check-scripts.json` gets a reason for each, in Encounter's words from [their check list](../../../director/tools/README.md). `unreviewedMax` goes from 24 to 17, and `docs/tools/check-scripts.md` is written again.

| Checks | Why CI leaves them out |
|---|---|
| `walk_check`, `city_push_check`, `knock_wall_check`, `launch_cuts_check`, `relief_check` | Each tests a switched-off feature |
| `launch_cost_check` | Too long for CI |
| `loader_check` | To retire; waits on Combat |

Checked: `check-scripts-table --check` (17 of 17), its self-test (23), `validate.js` (0 errors).

## One more, for Encounter

`sim/director/tools/swing_check.gd` runs nowhere: no workflow and no gate names it, and it isn't in Encounter's list. Their page says only `swing_check` was already in a workflow. That is `net/tools/swing_check.gd`, a different script with the same name. It stays unreviewed until Encounter says.
