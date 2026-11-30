# Settings rows that are not listed (UI & UX, 2026-11-29)

The rule (G20): **a setting that would change nothing in the build is not listed.** Nothing is removed. The option, its default and any saved value stay, and the row comes back by itself when what it controls is switched on.

| Row | Not listed while | Why it changes nothing | Who switches it back |
| :--- | :--- | :--- | :--- |
| Captions | the live barks are off (`data/narrative/live_barks.json`) | no spoken line is shown | Narrative's switch |
| Brace style (both players) | `brace_live` is off | the brace is not in the build | whoever makes the brace real |
| Always show damage rings, Damage ring thickness, Brink ring, Beat ring | `minimal_hud` is on | no ring is drawn | `minimal_hud` off |
| Place names | `minimal_hud` is on | the planet strip is not drawn | `minimal_hud` off |
| Transform: hold or toggle (both players) | `forms_live` is off | forms are off, so the press does nothing | whoever turns forms on |
| Info flashes | `hiding` is off | the only flash of this kind that is ever sent is "found", and no fighter can hide | the stealth fighter, or whoever wires danger sense |
| Show recipe | `recipe_live` is off | the readout is not drawn | whoever draws it |
| Keep tutorial hints up | `tutorial_live` is off | there is no guided first match, so no hint is sent | whoever builds it |
| Unlock all cosmetics (and so the Cosmetics section) | `cosmetics` is off | nothing reads it | whoever builds cosmetics |
| Touch layout, Left-handed touch layout | the player is not on touch | they only move the touch buttons | touching the screen (a phone starts on touch) |
| Window | the web build | the browser has its own full screen | desktop |

The flags are in `ui/data/features.json`. The lists are `HIDE_UNTIL`, `HIDE_WHILE` and `TOUCH_ONLY` in `ui/widgets/ui_settings.gd`.

**Touch.** The two rows are decided as Settings opens, from the last device used (a tap that opened it counts). Changing device while it is open does not move the rows under the focus; the next opening does.

**One that is not quite nothing.** "Always show damage rings" also tells the head flashes not to wait for a ring. With `minimal_hud` on, the head flashes still wait for a ring that is never drawn. That is a fault of its own, separate from the row.

**Still listed.** "Mark my fighter" no longer draws a label over the fighter under `minimal_hud`; it decides when the arrow at the screen's edge shows, and its help line says only that.
