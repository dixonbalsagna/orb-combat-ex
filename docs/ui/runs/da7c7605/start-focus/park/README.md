# start-focus: the testers' package opens the setup page on Start (UI, 2026-12-18)

First-five-minutes item 6, on Legal's conditions (RL-410). **Only in the testers' package** (`testers_package`): main, and every build without the package, are exactly as before.

**Apply after `pile-on-teaching`** (both edit the same places of `hud_check.gd` and the spec, so this is cut on that one).

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `start-focus.patch` | c9713777c5cd | UI's: `ui/hud/ui_hud.gd`, `ui/widgets/ui_menu.gd`, `ui/tools/hud_check.gd`, `docs/ui/hud-spec.md` (section 100). No data, no words, no grant |

## What a friend sees
- Pressing a mode on the list takes them to its setup page with the **lit row on "I understand, start"** (it was Players), and the notice and its lock line in full from the first frame.
- A Start press **does nothing in the first second** of the page (`START_GUARD` = 1.0 s), so the press that chose the mode cannot start the match; after that a fresh press starts. A key's repeat events were already ignored. Back and B leave in one press.
- **Difficulty moves next to Start** (the row just above it), so choosing Easy is Up, a left or right, Down: QA counted 19 presses for Easy with the focus on Start and the level six rows up. Only the order changes.

## Legal's conditions (RL-410)
(a) the notice is whole on the first frame at 1280 by 720 and 1280 by 800: held (`fits`, the words word for word); (b) the choosing press, a held button or a repeat cannot start: the guard is 1.0 s, repeats are ignored; held; (c) Back and B leave in one press: held; (d) the notice is spoken before the focused row if the row is spoken aloud: **not mine to hold, Accessibility reads it**; (e) the testers' switch only: held; (f) QA changes the guide with it.

## Checks
CHECKS
