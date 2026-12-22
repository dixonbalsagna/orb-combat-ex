# reach-match-nixos: why the NixOS keyboard step closed before the first frame (Tools, 2026-12-22)

Patch: `reach-match-nixos.patch` (sha1 dc2432d3). Applies on 04cf22f4d. Two files, both used only by the by-hand checks: `tools/first-run/reach-match.sh`, `.github/workflows/linux-start-check.yml`.

## Run 51023156915

A match is now reached by keyboard on Ubuntu. NixOS still fails: status 1, 0 frames, a one-line log that never printed.

**What differs from the start check that passes in the same container** (read from the workflow and the log):

1. **The line was lost.** The script printed the program's error through `sed`, and the `nixos/nix` image has no `sed` (the virtual screen's lines vanished the same way). The container helper reads those lines to make any folder `steam-run` needs, so it saw nothing. In the start check the same helper made `/etc/zoneinfo` and went on: most likely that is the lost line here too. **Not proven until a run prints it.**
2. **No graphics driver.** The start check is headless. The window probe printed "drivers seem not to support the required OpenGL version": NixOS keeps its drivers at `/run/opengl-driver`, and the container has nothing there.

## The change

- The lines are indented by a shell loop, not `sed`, so the helper sees a missing folder and tries again.
- Before the two steps that open a window, mesa is linked at `/run/opengl-driver`.

## Checked, and not

- `sh -n`, the Linux check's self-test 16 ok, `check-workflows`, `check-workflow-shell`.
- **Not run on a runner.** Whether software mesa under `steam-run` draws a match is the thing the run will say.
