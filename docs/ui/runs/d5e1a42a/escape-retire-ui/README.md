# Parked: the UI side of w14 (Escape retired), after target-clicks-ui

UI & UX, 2026-12-20, on the EP's brief. **Use this in place of `w14-escape-retire/needs-ui.patch`.** Controls' patch does not apply after `target-clicks-ui`, which already makes all three of its edits (the label, the help, the place in the Remap order).

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `needs-ui-after-target-clicks.patch` | UI | the How to play touch line "Escape: swipe up on Guard" goes (w14 removes the swipe); a check row; the page's sentence | f2aa8ce24208 |

Land order: `partner-view`, Controls' clicks park, `target-clicks-ui`, then `w14` (without its `needs-ui.patch`) with this.

With the others, none of the stale Escape words is left: the six legend rows, "Escape (get out of a fight)", the vanish line and Remap's words go with `target-clicks-ui`; the touch line goes here.

Gates on that whole stack: `hud_check` 9,255, 0 failed; `frame_cost_check` 14, 0 failed; validate 0 errors; data job one step fails, the same one main's copy fails in a scratch tree.
