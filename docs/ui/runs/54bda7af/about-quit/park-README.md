# about-quit (UI & UX, 2026-11-30): the About line names sound and music (RL-305); Quit on the single start screen

Parked, not landed. `about-quit.patch`, sha1 **8f585e4c3c97**, 10 files, all UI's (`ui/`, `docs/ui/`, `localization/pseudo/ui/data/`). **No grant.** Apply with `git -c core.autocrlf=false apply`.

Independent of `captions`: either can land alone, and `captions` applies cleanly on top of this one. With both applied: `hud_check` 8877 and `text_size_check` 2546, 0 failed, and the repo gates exit 0.

## 1. The About line (RL-305)

`howto.json` and `hud_check`'s `ABOUT_MADE`: "...drafted its art, animation data, **sound, music,** dialogue, UI text and design documents." The rest of the line is unchanged.

## 2. Quit on the single start screen (Legal's note)

- The single screen is the card (a touch screen, a window under 1000 by 600) or its rail form (a window too short for the list of modes). Both now have **Quit**, wherever the pause list has it (an installed build, `menu_modes` on).
- It asks first, as everywhere else: "Close the game?" with Close the game and Stay, **Stay lit**. B or Esc stays. The host's Escape asks the same question.
- In the browser nothing changes: there is no Quit, and Not now keeps its corner.
- No new words: Quit, "Close the game?", Close the game and Stay are the ones already used.

**Fixed on the way:** if the screen stopped being the Rail's while the list of modes or the setup was open (a touch, a narrower window), the older card was drawn but the keys and pad still walked the list's rows underneath. The drawn card's rows are now the ones walked, and the page comes back when the Rail does.

## Found on main, fixed by this patch

`node tools/l10n/pseudo.mjs --check` fails on main since 3ead707c: Legal's fixed AI line now names sound and music, so the pseudo-locale keeps it in English, and the committed copy was not regenerated. This patch regenerates it.

## Not changed here (flags)

- `tools/site-notice.json` and `tools/site-notice-offline.json` (Tools and Legal) still say "drafted its art, animation data, dialogue, ..." without sound and music.
- The older card (a window under 1000 by 600, or a touch screen) carries **no AI line**; the rail form and the list of modes do. Documented before (`docs/ui/menus-a1.md` section 13); noted because this is the screen Legal was looking at.

## Proof

- `hud_check` 8846 checks, 0 failed; `text_size_check` 2522, 0 failed (with the installed game's first screen and the question card at every size and step); `restart_check` 0 failed (`runs/checks.txt`).
- Tools' mode smoke, solo and two players, 24 steps each, 0 failed: the game still closes itself through Quit.
- The pseudo-locale overflow report reads the same as on main (the start card does not fit at 360 by 640 on main, in English too).
- The new checks fail when the code is broken on purpose, six of them (`runs/mutation.txt`).
- Repository gates all exit 0 on a fresh export plus the patch (`runs/gates.txt`).
- Neither change touches the sim.

## Look gate

Stills in the git-ignored `docs/ui/img/run/about-quit/`:
- `card-900x560-before-after.png`: the card. Quit takes the top right corner and Legal's warning wraps to four lines instead of three. Nothing else moves but the card growing by one line.
- `rail-1000x600-before-after.png`: the short window's rail form. Quit sits beside "I understand, start"; nothing else moves.
- `question-900x560-after.png`: the question on a small screen.
- `about-1280x800-after.png`: the About page with the new sentence.

Taken from the HUD demo with Not now switched off in a scratch copy, so the browser build shows what the installed game does.
