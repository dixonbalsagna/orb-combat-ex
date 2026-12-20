# The friend's copy, part 1: preset, switch list, music left out, words (Tools, 2026-12-20)

The EP's brief, on Legal's checklist (RL-424 to RL-429). No network in it; no build of the friend's copy was made.

`git -c core.autocrlf=false apply docs/tools/pending/friend-preset/friend-preset-part1.patch` (0 CR bytes; cut on 040214400, applies to f7982a64e).

## What is in it

- `--audience friend` in `tools/desktop-local-build.mjs`: a testers' package (same refusals, lock, menu) with the list built in and read back. Mac by default, Windows optional.
- `--platform macos`: the "macOS" preset, universal and ad-hoc signed, in a `.tar.gz` with the program's executable bit set inside the app. The record says it has not been started on a Mac.
- `tools/friend-switches.json`: 38 trial rows (all but music), Pile-On and the planet dials; `online` is null. `tools/friend.mjs` reads it: it refuses music, the safety keys, `lan_play`, an unknown or repeated row, or a row without what it needs.
- Music: the two folders excluded from the export; the built pack's file list is checked.
- Words: PW-7M / PW-7 and the log files as PRIVACY; PW-8 and PW-9 in the testers' sections; the Mac report key; Legal's add-on block in NOTICES.txt. Each is held to Legal's page by the self-test.

## It refuses to build today, on purpose

1. `online` is null: the README would describe online play that is not there.
2. `tools/webrtc-licenses.txt` is missing: RL-428 wants the full license texts, from the add-on's zip and pinned sources.

Part 2 (after Netcode's path lands) fills both, packs `net/` and the add-on, and allows its library in the folder check. A testers' build's own gates still apply: Orb's recorded yes, final words, the report-channel line.

## Checked

In a scratch clone: desktop-package self-test 257 of 257; desktop-local-build self-test 64 of 64; the data job 41 of 41; `--audience friend` is refused with both reasons before anything is copied, and `--trial` is refused.

**Not run:** any export or package, macOS or Windows. The macOS packing code has no test against a real export yet.

## For Legal

The testers' words the friend's README is made from still speak of a download through a "key" (the permission page and "Who this build is for") and of a "Steam Deck". PW-8 replaces the itch.io sentences only.
