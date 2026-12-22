# reach-match-focus: the keyboard check pressed past Start (Tools, 2026-12-22)

Patch: `reach-match-focus.patch` (sha1 b68c9828). Applies on 86540e33b. One file, `tools/first-run/reach-match.sh`, used only by the by-hand Linux and Mac checks.

## Run 51008575168

Every start check passed, glibc 2.28 included. Only the two keyboard steps failed.

**Ubuntu, cause found in the code.** The friend's build carries the testers' menu (`testers_package`), and with it the setup page opens with the focus already on "I understand, start" (`ui_hud.gd`, `_menu_arrive_start`). The script pressed Up twice first, so Return chose another row and the match never began: one still picture, no report file. It also pressed sooner than the page's one-second guard. The developer keys are not the cause: F9 needs `report_this`, which is on. The match page change in 86540e33b is not the cause.

**NixOS, cause not known.** The program ended before 60 frames and its log was empty. The patch adds what would show why: the exit status, the frame and log-line counts and the virtual screen's last lines.

## The change

- No Up presses; 90 frames' wait before Start (the guard is 60).
- 240 frames' wait after Start for the planet to load, before the card is closed.
- The failure lines above.

## Checked, and not

- `sh -n`; `linux-start-check-selftest.mjs` 16 ok.
- **The script has not run with the change.** It needs a runner, after this lands: dispatch both checks again.
