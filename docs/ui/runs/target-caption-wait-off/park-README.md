# target-caption-wait-off: drop the wait for Audio's knock class (UI & UX, 2026-12-09, the EP's brief)

Audio's `horde.target` class is on main (8c330dffc). The list `TARGET_CAPTION_WAITS` in `ui/tools/hud_check.gd`, added by w11-target-words (e4e33fd86) so the stale-rule row would let the caption rule stand before Audio's sound existed, is not needed any more. Against main 5bbc5529c. Not applied. Patch sha1 1881442e.

| File | Change |
| :--- | :--- |
| `ui/tools/hud_check.gd` | the list and its comment removed; the stale-rule row checks `horde.target` like every other rule (one clause fewer) |
| `docs/ui/horde-ui.md`, `docs/ui/sound-captions.md` | the "waits for Audio" wording removed |

Nothing the player sees changes: no data, no string, so no pseudo or strings.md change. Nothing reaches the sim. 0 CRLF; applies to a fresh 5bbc5529c and gives the three files byte for byte. Records: `runs/checks.txt`.
