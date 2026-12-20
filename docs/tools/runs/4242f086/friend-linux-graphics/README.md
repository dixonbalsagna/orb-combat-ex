# Linux check: the graphics probe, the flake line first, Intel graphics notes (Tools, 2026-12-20)

For the EP. **Apply after `friend-linux-words`.** One patch, `friend-linux-graphics.patch` (Tools' paths only). Frozen until you commit it. Nothing here is run.

- `linux-start-check.yml` gains one **probe, not a check** (`continue-on-error`, named so): the program is started with a window on a virtual screen under `steam-run-free` (`--display-driver x11 --rendering-driver opengl3`) and its own renderer lines are printed. It answers whether the compatibility environment brings a GL stack of its own, or a real NixOS must supply one from the host's `/run/opengl-driver`. It says nothing about a real GPU. Its `--privileged` is the third of the workflow's three `steam-run-free` steps.
- The flake line is tested first and the `nix-shell` line second (already so; now held by the self-test, 14 checks). **The README's order is Legal's** (`friend-readme-words-linux.md` has `nix-shell` first): the swap needs Legal, then the code follows and the self-test reads Legal's page.
- `docs/tools/friend-linux-plan.md` section 7: flakes and recent integrated Intel graphics under Mesa's `iris` driver, written as platform facts only. **I cannot confirm it needs nothing extra without one real start**; the section gives the reasons, the sources, the usual catch (the host driver path into the environment; the `MESA-LOADER` / `libGL error` line) and what the troubleshooting line should say (Legal's to word).

Checked: data job 45/45 (with Park A and `friend-linux-words` applied). Content screen 0.
