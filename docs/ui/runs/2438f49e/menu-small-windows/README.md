# Online, LAN and Practice at every window size from 960x540 (parked 2026-12-22)

For the branch after copy2b, on top of `guide-beside/guide-pad.patch`, `setup-hints/setup-hints-and-card-row.patch` and `menu-hook-code-mark/menu-hook-code-mark.patch`.

`git apply docs/ui/pending/menu-small-windows/menu-small-windows.patch`

## The fault

The start menu showed its list of modes only if the window was at least 1000x600, at least 1.3 times as wide as tall, and both the list and the setup page fitted whole. Otherwise it fell back to the old single card, which has no Practice, Play over a network or Play online. That took in a maximised window on a 720p screen (about 650 high), a 1280x1024 screen, and large text on small windows.

## The fix

- Both pages show from 960x540, at any shape, keyboard and pad.
- Rows close up first. A list that still does not fit scrolls with the lit row in view, with a mark above and below; the mouse wheel and a press on a mark move it. Nothing is ever left off.
- The setup page, only on a window too short for both right-hand cards, drops "This match" (it repeats the rows). Legal's flashing notice stays whole.
- Under 960x540 the single card stays, as before.
- A window that showed the list before looks as it did.

Practice is listed and still says "Coming": it is not built.

## Checks

`_start_pages_rules` in `hud_check`: six window sizes (960x540, 1000x600, 1280x650, 1280x720, 960x1000, 1280x1024), both text sizes, keys and pad, every row walked down and up. It fails on the code before this patch. Two older rows changed with the rule: the AI line now starts at 960x540, and the short-window Quit rows are on the list, not the single card.
