# The public menu hook and the code-on-the-way mark (parked 2026-12-22)

For the branch after copy2b, on top of `guide-beside/guide-pad.patch` and `setup-hints/setup-hints-and-card-row.patch`.

`git apply docs/ui/pending/menu-hook-code-mark/menu-hook-code-mark.patch`

- **The hook** (docs/ui/menu-hook.md): three calls on the HUD for a tool: activate a menu item by its id, go back one page, and say which page and which network card are up. It changes nothing a player sees and does not touch the sim.
- **The mark** (docs/ui/online-cards.md): while "Getting your code…" is up, a slow, low-contrast quarter ring turns under the words (2.4 s a turn, nothing blinks). After 3 s the line changes. Under Reduce motion only the text changes.

**New words, for Legal:** "Still looking. This can take a few seconds more."
