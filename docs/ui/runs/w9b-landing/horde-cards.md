# horde-cards (UI & UX, 2026-12-07; the EP's brief; Animation's find)

Parked, not landed. UI only: it moves no golden.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `horde-cards.patch` | efa418ace660 | 4, all UI's: `ui/widgets/ui_cards.gd`, `ui/widgets/ui_barks.gd`, `ui/tools/hud_check.gd`, `docs/ui/horde-ui.md` |

No words, no data, no pseudo or strings change.

## The fault

`UiCards.draw` looped over every body and indexed the two card columns. A horde match has five bodies, so from the third on it stopped with a script error every frame the layer drew, and the world card (drawn after the loop) never showed. `UiBarks.draw` had the same fault waiting: a line spoken by a pack body would have indexed a third bark lane. Nothing makes a pack body speak today (none did in 90 s), so that one had not shown.

## The fix

- Cards are drawn for the two columns only. A pack body's wound cards are not drawn (it has no plate or column).
- A pack body's line, if one is ever spoken, shows in the second bark lane. It is shown rather than dropped, because it is the subtitle of something heard.
- Two-fighter matches draw as before.

## Proof

- Two new `hud_check` rows with a five-body HUD, reading what was drawn (a script error does not fail a check): the player's wound card and the world card draw; a pack body's card does not, and its line does. **Both fail on main**, both pass with the patch.
- A 90 s headless Pile-On run: 1116 `SCRIPT ERROR`s before, 0 after.
- `hud_check` 8969, 0 failed; `text_size_check` 2702, 0 failed; package self-test 248; content screen 0; 0 CRLF. Records in `runs/`.

## Not covered

- The run had one idle player and stayed in the first wave; later waves and two players were not run.
- No look comparison: the change draws what was meant to draw (the world card in a horde match) and nothing new.
