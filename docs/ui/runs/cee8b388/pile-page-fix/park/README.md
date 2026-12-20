# Parked: the Pile-On How to play page says its own lines again

UI & UX, 2026-12-20. **A live bug on main, mine; it applies on main on its own and can land first.**

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `pile-page-fix.patch` | UI | `ui/widgets/ui_howto.gd` (one condition), `ui/tools/hud_check.gd` (a check) | 65d910caf604 |

## The bug

With `forms_live` off, How to play swaps the text of a "plan"-icon line for the first page's "You are the fighter..." sentence. The Pile-On page uses that icon three times, so it showed that sentence three times in place of its waves line, its break line and its friend line. It shows wherever `pile_on_teaching` is on, which includes Orb's build.

## The fix and the gates

The swap applies only on the first page. The new check fails on the old code and passes on the new. `hud_check` 9,243, 0 failed; data job one step fails, the same one main's copy fails in a scratch tree.

Not run: `frame_cost_check` (no in-match drawing changes), a still of the page.
