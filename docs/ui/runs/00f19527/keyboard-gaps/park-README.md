# keyboard-gaps (UI & UX, 2026-11-30): Game Design's ruled keyboard gaps 1 and 3 to 5

Parked, not landed. Words only, in menus and teaching lines: nothing on, over or between fighters is added. No grant needed. Cut on c7fe144f, applies cleanly on f4bbab7f.

`keyboard-gaps.patch` (sha1 37ff8f85a0ed, 11 files; re-cut with Game Design's answers on the four readings).

## What changes (docs/design/keyboard-wording.md, "UI's five gaps", with Controls' corrections)

| Gap | On a keyboard |
| :--- | :--- |
| 1 | How to play draws the Beam line: "Beam: hold Q, hold an arrow key, let go to fire." Shared: "Beam: hold E, hold B and the movement key toward them, let go of B to fire." Brace stays hidden; its unused template is gone |
| 2 | Nothing (row 9 is Full touch only) |
| 3 | Both players' beam struggle push helps name their own keys, with the shared keyboard's wording as ruled |
| 4 | The push choices are "Arrow keys", "W A S D" or "Strike key", and "Attack keys" |
| 5 | The brace style help is the keyboard's tap, with each layout's guard, movement and brace keys, for both players; its choices are "Tap" and "Key only" |
| Controls | On the shared keyboard the teaching and fire-back lines say the strike key is held toward them: "Hold B and the movement key toward them (A or D): beam. Let go of B to fire." and "E + B toward them: fire back" |

**One change a controller player sees:** player two's push and brace style helps said "The same for player two when two people play. Player one's is the one above." They now say what player one's say: the push help opens "How player two pushes", and both end "Player one's is the row above." Player one's controller words and every other pad and touch line are unchanged.

## Game Design's answers on the four readings (docs/design/keyboard-wording.md, f4bbab7f), all in

1. Corrected: player two's controller push help opens "How player two pushes".
2. Corrected: player two's keyboard brace help ends "Player one's is the row above."
3. Confirmed: the swapped keyboard's push help opens "W A S D:".
4. Corrected: the shared teaching line names the key, "Let go of B to fire." (right half: "[").

## Proof

- `hud_check` 8828 checks, 0 failed; `text_size_check` 2450, 0 failed; `restart_check` 0 failed (`runs/checks.txt`). On c7fe144f plus the patch.
- Each template is printed on one player, swapped, shared left and shared right; both players' rows are read from a real HUD with two people on the shared keyboard, then with player two on a pad.
- The new checks fail when the words are broken on purpose (`runs/mutation.txt`, run on the first cut).
- `text_size_check` now shows the whole keyboard help of both push and brace rows on the solo, swapped and shared layouts at every size and step, and fits How to play on the shared keyboard.
- Repo gates on f4bbab7f plus the patch: all exit 0, content screen included (`runs/gates.txt`). Tester names were not part of that screen: the list is on Orb's PC only.

## Look gate

`docs/ui/img/run/keyboard-gaps/howto-keyboard-before-after.png` (git-ignored). BEFORE | AFTER, web build of the HUD demo, How to play's controls page on a one-player keyboard: the Beam line is added.
