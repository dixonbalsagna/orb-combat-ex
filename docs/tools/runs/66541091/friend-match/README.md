# friend-match: the Mac and Linux checks reach a match by keyboard (Tools, 2026-12-21)

Apply `friend-match.patch` (after `native-window` and `g4-native`; it touches none of their files).

- `tools/first-run/reach-match.sh`: starts the built program, presses the keys a person would, plays on, presses F9. The proof of a match is the file the game saves.
- `linux-start-check.yml`: that match on Ubuntu and under `steam-run-free` in the NixOS container.
- `mac-check.yml`: a copy with the download mark is blocked, the README's Terminal line clears it, and the same script tries a match (macOS may refuse scripted keys).

Checked: the Linux check's self-test 16 ok, workflow checks, data job 46/46. **The script has not run yet**: it needs a runner.
