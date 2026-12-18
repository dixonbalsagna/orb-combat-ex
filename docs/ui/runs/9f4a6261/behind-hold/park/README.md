# behind-hold: the behind-you hint holds its time and counts only once it has been up a second (UI, 2026-12-18)

QA's record `docs/qa/runs/27e84805/pile-on-page`: with `pile_on_teaching` on, "Behind you. Dodge or guard." passed every check except Legal's "still for a second or more" on the **first** hint of a run. At about T 1.95 s the chase line ("Tap an attack to chase...") overwrote it within 0.00 to 0.05 s in all three runs, and the hub still counted the hint as shown. **The switch stays off until this lands.**

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `behind-hold.patch` | bcbe2dade5bf | UI's: `ui/core/ui_event_hub.gd`, `ui/core/ui_fighter_model.gd`, `ui/tools/hud_check.gd`. No data, no words, no grant |

## What changes
- **The hint holds the row for its whole time.** `UiFighterModel.teach_hold` (seconds) protects the teaching line now up: `UiEventHub._teach` returns false and changes nothing while a held line is up. The behind-you hint sets it to its full 1.5 s (`BEHIND_SECONDS`), so the chase line, a refusal word or any other line waits; nothing replaces it. The one exception is the long "You're out" line, which forces its way in.
- **The chase line waits and is not counted.** The chase hint counts toward its first three only when it was actually put up (`_teach` returned true), so one that met the held hint is not lost from its three.
- **The hint counts only once it has been up a second** (`BEHIND_COUNTS_AFTER` = 1.0 s, counted in `UiEventHub.advance`); one that goes before a second (a reset) is not counted. A second behind-you cue cannot come while one is pending.

## Checks
- New part of `_pile_on_teaching_rules`: the hint and the chase line at the same instant (the hint stays, the chase is not counted), still the hint at half a second and not counted, counted and still up past a second, gone past 1.5 s and the chase line free to come after; the earlier rows (the first three per seat per run, never the computer's seat, none from the front, none with the switch off) kept, with the hint's own 1.5 s run between them.
- **hud_check 9242 checks, 0 failed in the plain tree.** The Pile-On pair of `frame_cost_check` (900 frames, savings off against on): 7 checks, 0 failed in the plain tree and in Orb's state. Data job (41 steps, scratch tree with no .git): identical on main and on the patch.
- **Not run: the full Orb-state hud_check** (the EP's instruction: it does not finish on this head under load; CI's Orb-state jobs will show). A partial run of the horde rules in Orb's state and in the plain tree both show three `_horde_refuse_rules` rows failing, a property of running those rules alone (they need state an earlier rule of the full run sets); the full plain run passes them.

## Apply
`git apply behind-hold.patch` on main (cut on `9f4a62612`; the three files are unchanged since).
