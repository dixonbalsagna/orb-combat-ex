# The friend's Linux words in code (follow-up to Park A) (Tools, 2026-12-20)

For the EP, on Legal's RL-452 to RL-457. **Apply after `friend-linux-park-a`** (it replaces that park's "refused until Legal's words" gate). One patch, `friend-linux-words.patch` (sha1 in the report; Tools' paths only). Frozen until you commit it.

## What changes

- **`tools/desktop-package.mjs`:** `PW7L` (Legal's PW-7L, word for word) is the Linux privacy block; `FRIEND_LINUX_LINES` are Legal's Linux run lines (the checksum check, no sudo, the one `nix-shell -p steam-run-free --run "steam-run ./orb-combat-ex.x86_64"` line, the two engine options to try, no firewall or router changes, no home-network mode) and take the place of the testers' Steam Deck line; `runLines('linux', friend)` and `friendNotice(..., 'linux')` use them. The "words not in yet" gate (`FRIEND_LINUX`) is gone. No file is shipped for NixOS, no "ask Orb" line (RL-457).
- **`tools/desktop-local-build.mjs`:** the Linux refusal is lifted. The record's closing line says "named friends" (RL-452). The friend build reads `lan_play` back from the built program and fails if it is on.
- **`tools/friend-state.mjs`:** `read` fails if `lan_play` is on in the program (absent or false is right).
- **Self-tests:** the code's PW-7L and Linux run lines are held against Legal's pages (the privacy-words page and `friend-readme-words-linux.md`, read at test time, so a change by Legal fails the test until the code follows); the Linux README is held to say computer, carry PW-7L then the log files and the `steam-run-free` line, say there is no LAN mode and tell the friend to open no port; a whole Linux friend package passes `verify`, and one missing a run line is refused. Docs: the plan's status and `linux-start-check.md`.

## `lan_play` is off in the friend's Linux copy (RL-455, asked of Tools)

Confirmed in three places: the list cannot turn it on (`lan_play` is one of the fixed safety keys the friend list refuses); `--lan` is refused for any copy but Orb's own Windows build; and now the build and `friend-state read` read it back from the built program and fail if it is on. Main does not hold the key at all, so it reads absent (off).

## Checked (clean clone with Park A applied)

Data job 45/45. Self-tests: package 272, local-build 68. Content screen 0. No document names a person's distribution or machine: NixOS appears only as the system the tool supports.

## Not done

Nothing was run on NixOS or a Linux runner; `linux-start-check.yml` is still to be dispatched once Park A is on origin/main. A Linux friend package has not been built (the build still refuses without Orb's recorded yes, final tester words and the online path).
