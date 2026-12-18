# hud-check-teaching-state: the older hud_check rows run with pile_on_teaching off (UI, 2026-12-18; the EP's urgent CI item)

**CI's Orb-state HUD check failed 9 rows on 65c1ef57e**, since the trial row turned `pile_on_teaching` ON in Orb's state: the teaching row itself ("switch off or another mode changed the pages") and the rows about three strengths, the right hand, the first press words, the legend's beam and the keyboard words. Cause: those rows read the legend's rows and the Controls page and were written for the HUD as it was; with the switch on, a Pile-On's mode name left in the static `UiData.name_mode` by an earlier rule (a Pile-On rule's HUD) takes the grab and the beam out of those pages. The teaching rule itself used `set_feature(..., null)` for "off", which in Orb's state is the data's true.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `hud-check-teaching-state.patch` | 861f0d2ea98f | UI's: `ui/tools/hud_check.gd` only (a test change; the game is unchanged) |

## The fix
- `_run` starts with `pile_on_teaching` **false** and the mode clear, as it does for `guide_column` and `minimal_hud`: the older rules look at the HUD as it was, and `_pile_on_teaching_rules` turns the switch on itself.
- `_pile_on_teaching_rules` sets `false` (not null) for its off case and leaves it false.
- `_horde_rest_banner_rules` leaves the mode clear.

## Checks
- In Orb's state (`tools/orb-state.mjs`, 41 keys, 0 wrong; `pile_on_teaching` on by the trial row), the teaching rule and the five rule functions of the failing rows, in the order they run after it: **129 checks, 0 failed with the patch**; without it the teaching row fails (the other eight did not fail in this cut of the run: they need other rules' leftovers that a partial run lacks, which is why the fix does not depend on them).
- Data job (41 steps, scratch tree with no .git): identical on main and with the patch.
- The full Orb-state hud_check on the patched tree: see the report; it had not finished when this was parked.

## Apply
`git apply hud-check-teaching-state.patch` on main (cut on `65c1ef57e`).
