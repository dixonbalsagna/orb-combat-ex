# reach-match-retry: a lost key press, and NixOS's private /tmp (Tools, 2026-12-22)

Patch: `reach-match-retry.patch` (sha1 b8b276ff). Applies on 5a6c4fc43. `tools/first-run/reach-match.sh` and `.github/workflows/linux-start-check.yml`, both used only by the by-hand checks.

## Runs 51028122449 (Linux) and 51023162010 (Mac)

- **Ubuntu:** the same keys reached a match in run 51023156915 and not in this one: a still menu, no report file. The script pressed Return twice and assumed both landed. Most likely the first was pressed while the screen was still coming up. **Read from the frame counts, not proven**: no picture is kept.
- **Mac:** the same, on its first try at the keys (macOS did not refuse them).
- **NixOS:** the graphics now work (the probe draws OpenGL with Mesa's llvmpipe) and the line about `/etc/zoneinfo` came through and was acted on. Then the game ran but wrote no frame: thousands of movie-writer errors. `steam-run` gives the program its own `/tmp`, so the frames folder under `/tmp` was not there for it.

## The change

- Return is pressed, then F9, up to five times, until a report file exists. F9 saves nothing on a menu, so the file is the proof.
- The NixOS step works in `/reach-work`.

## Checked, and not

`sh -n`, the Linux check's self-test 16 ok, `check-workflows`, `check-workflow-shell`. **Not run on a runner.**
