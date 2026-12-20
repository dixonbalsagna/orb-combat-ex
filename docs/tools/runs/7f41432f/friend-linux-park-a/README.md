# Park A: the friend's Linux copy (preset) and the Linux start check (Tools, 2026-12-20)

For the EP, from `docs/tools/friend-linux-plan.md`. One patch, `friend-linux-park-a.patch` (sha1 231022f5, cut on 7f41432f4, applies on main now), Tools' paths only plus one CI step line. Frozen until you commit it. **Built and self-tested; the workflow has never been run** (it needs a hosted Linux runner).

## What lands

| File | What |
| :--- | :--- |
| `tools/desktop-package.mjs` | `FRIEND_LINUX` (empty until Legal's words are in); `friendNotice(..., 'linux')` and `runLines('linux', friend)` take the pairs ("your own computer", no key, no Steam Deck), the Linux privacy block and the whole friend run steps from it, and **refuse with a plain reason while it is empty**; the testers' Linux words are unchanged |
| `tools/desktop-local-build.mjs` | the friend takes `--platform linux`; `--platform all` is Windows, Mac and Linux for the friend only; the friend build is **refused for Linux** (before anything is built) while Legal's Linux words are not in |
| `tools/friend-state.mjs` | `apply` also excludes the music from the Linux preset (it did Windows and Mac only; the Linux workflow and the Linux build need it) |
| `.github/workflows/linux-start-check.yml` | by hand, `ubuntu-24.04`: exports the friend's-state Linux program, prints the glibc it needs (fails above 2.28), starts it headless in AlmaLinux 8 and Ubuntu 20.04 containers and in the `nixos/nix` container (the stock program must FAIL there; then it must start under `steam-run-free`, by the flake line and the `nix-shell` line), each printing the project's match hash. Numbers only |
| `tools/first-run/linux-start-check-selftest.mjs` | 12 checks holding the workflow to its promises; I tried nine breakages (a published port, a writable mount, an upload, a control that does not fail, a higher glibc, an unpinned action, `--privileged` on the old-glibc start, a remote-access step) and each was caught |
| `tools/desktop-package-selftest.mjs`, `tools/desktop-local-build-selftest.mjs` | Linux words refused when empty and the plumbing held with made-up words; `all`; the Linux preset excludes music |
| `.github/workflows/ci.yml`, `docs/tools/linux-start-check.md` | the self-test as a data-job step (name quoted); how to run it and what it does not prove |

## Checked (clean clone at 7f41432f4 plus the patch)

Data job 45/45 (was 44). `check-workflows` ok (23 files), `check-workflow-shell` ok, `check-workflow-paths` ok. Self-tests: package 270 (was 266), local-build 67 (was 66), linux-start-check 12. Content screen 0.

## Not done, not known

- **Legal's Linux words are not in.** A friend Linux copy cannot be made until `FRIEND_LINUX` holds Legal's pairs-and-run-steps-and-privacy block (plan section 1); nothing here guesses them. The build says so and refuses.
- **The workflow's first run is the test.** Open points I expect it to answer: whether `nix run nixpkgs#steam-run-free` starts the program in the `nixos/nix` container (`--privileged` and a user namespace on a hosted runner), whether the official image has the loader missing as NixOS does (the control checks that and fails the job if not), and the real glibc number (2.28 is the template's, measured on this PC's copy).
- **It proves the loader and library search, headless.** Graphics, sound, Wayland, a GPU's driver path and the tester's own NixOS are one real start away, and the README asks for that report.
- The add-on's `.so`, the manifest rule and the Linux reading (G21) are plan steps 3 and 5 and wait for Netcode's online path and the scene comparison.
