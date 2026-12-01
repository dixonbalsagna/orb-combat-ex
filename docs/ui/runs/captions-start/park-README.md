# captions-start (UI & UX, 2026-12-01): a Captions box on the start menu

Parked, not landed. `captions-start.patch`, sha1 **f386ac572223**, 10 files, all UI's (`ui/`, `docs/ui/`, `localization/pseudo/ui/data/`). **No grant, nothing under `tools/`.** Cut on 19b671c2; applies on 06e6f371.

## What it does

- A **Captions** box beside the others, on the setup page and on the single start screen (card and rail). Off by default; it shows what Settings has now, and **Start** saves it to the same key (`edge_captions`), so it can be on before the first match.
- It is a word of its own (`prompt.menu_edge_captions`, "Captions"). The box for tags on spoken lines stays "Sound tags", and stays hidden while those lines are off.
- The list of modes (the first screen on larger windows) has no boxes; the box is on the next page, before the match.

## The room it takes

The setup page is full: one more row does not fit on the shorter windows. So a page **that fitted without the box and does not with it** closes its rows up (no gap between them, less under the title), and if that is not enough also drops the small "ORB COMBAT EX" line above the title. Rows stay 48 dp.

- Which pages tighten (keyboard or controller hints, with a version line): the setup page at 1280 by 680; the single screen at 1000 by 600, and mid-match at 1000 by 600, 1024 by 640 and 1152 by 648 (keyboard).
- **No window size gets a different screen from before**: a page that did not fit without the box is left alone. Without this limit the tightening would also have changed the default window's first screen (below), which nobody asked for.

## Worth knowing (not changed)

A built game shows a version line at the foot of the menu. With it, the setup page does not fit at 1152 by 648, the window the desktop game opens, so **a built game there opens the single start screen, not the list of modes**, today and with this patch. `docs/ui/menus-a1.md` says the same. The tightening could be let onto that page to give the list of modes there; it is a one-line change, not made.

## Proof

- `hud_check` 8886 checks, 0 failed; `text_size_check` 2594, 0 failed (every size and step: the single screen fits, and the setup page and single rail fit with the box exactly where they did without it); `restart_check` 0 failed.
- Tools' mode smoke, solo and two players, 24 steps each, 0 failed.
- The new checks fail when the code is broken on purpose, four of them (`runs/mutation.txt`).
- Every command of CI's data job (30) exits 0 on a fresh export plus the patch (`runs/gates.txt`).
- One thing the longer-language report picks up: the start card no longer fits at 390 by 844 (a phone held upright) in the pseudo-locale, though it does in English. Phone layouts are parked (ADR 0011).

## Look gate

Before and after in the git-ignored `docs/ui/img/run/captions-start/` (the HUD demo, so no version line and with the browser's Not now):
- `setup-1280x800-before-after.png`: one more row; nothing else moves.
- `setup-1280x680-before-after.png` and `single-1000x600-before-after.png`: the tightened pages.
- `card-900x560-before-after.png`: the card; Screen shake moves down the first column and Captions heads the second.
