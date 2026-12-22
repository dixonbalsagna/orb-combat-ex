# Parked: in a Pile-On, player two leaves; no computer takes over

UI & UX, 2026-12-21. Apply after `pause-join-line`. Not touched by the new join rule: the EP's call whether it goes with the next copy or the drop-in work.

| Patch | Owner | sha1 |
| :--- | :--- | :--- |
| `pile-p2-left.patch` | UI | 191a8bab1c90 |

In a Pile-On the note reads "P2 left" (already in the game) instead of "P2 handed back to the computer", and the pause card's button reads "Player two leaves". A one-on-one is unchanged.

New words for Legal: "Player two leaves".

Gates: `validate.js` 0 errors, pseudo-locale rewritten.

**The long run (2026-12-21), all the next-copy parks and `up-partner-picture` together:** main's state passed `hud_check`, `frame_cost_check` (on its second go: the first failed one wall-clock row on a full PC), the LAN cards check and its negative control, pane, text size, loading, overflow and D-pad. Orb's state passed the same but the negative control and overflow, which were not run there; its three `hud_check` rows that failed are the remap screen under `up-partner-picture`, fixed by `remap-partner-view`.
