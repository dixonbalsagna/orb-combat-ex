# Parked: the partner inset promises no swing until there is one

UI & UX, 2026-12-21. Apply after `body-captions`, `online-first-time` and `loading-one-bar`.

| Patch | Owner | sha1 |
| :--- | :--- | :--- |
| `inset-no-swing.patch` | UI | ba9aeb47c7ff (recut: a blank line at the end of the doc dropped) |

With `features.json` `partner_swing` off (new, off): How to play's inset line reads "Your partner's strip shows when they need you or do something big." and the strip has no Up chip. Turn it on with the swing.

That line can only be seen today in a build made with `partner_inset` switched on; no trial row does.

Words: the line is the first sentence of one Legal cleared (RL-456), now keyed `prompt.howto_partner_strip`.

Gates: `validate.js` 0 errors, `pseudo.mjs --check` current.

**The long run (2026-12-21), all the next-copy parks and `up-partner-picture` together:** main's state passed `hud_check`, `frame_cost_check` (on its second go: the first failed one wall-clock row on a full PC), the LAN cards check and its negative control, pane, text size, loading, overflow and D-pad. Orb's state passed the same but the negative control and overflow, which were not run there; its three `hud_check` rows that failed are the remap screen under `up-partner-picture`, fixed by `remap-partner-view`.
