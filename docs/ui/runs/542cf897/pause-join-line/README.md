# Parked: the pause card's join line, for the next copy

UI & UX, 2026-12-21. Apply after `body-captions`, `online-first-time`, `loading-one-bar` and `inset-no-swing`. Stands alone.

| Patch | Owner | sha1 |
| :--- | :--- | :--- |
| `pause-join-line.patch` | UI | 667e06005cce |

The card said "Player two: press any button to join". No button joins from the card (a press goes to its buttons), so it now says "Player two: resume, then press any button to join", in all four forms. The setup page borrowed the line; it keeps today's words, under its own keys. Both change again with the drop-in work (Controls' Start-only join).

New words for Legal: "Player two: resume, then press any button to join" (also "... any button on a controller ...", "... press {key} on the keyboard ...", "... press T ...").

Gates: `validate.js` 0 errors, pseudo-locale rewritten.

**The long run (2026-12-21), all the next-copy parks and `up-partner-picture` together:** main's state passed `hud_check`, `frame_cost_check` (on its second go: the first failed one wall-clock row on a full PC), the LAN cards check and its negative control, pane, text size, loading, overflow and D-pad. Orb's state passed the same but the negative control and overflow, which were not run there; its three `hud_check` rows that failed are the remap screen under `up-partner-picture`, fixed by `remap-partner-view`.
