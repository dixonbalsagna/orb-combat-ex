# Linux run lines after Legal's RL-459 (Tools, 2026-12-20)

For the EP: land this with Legal's changed pages (`docs/legal/friend-readme-words-linux.md`, `friend-note-linux.md`), together, so CI never sees one without the other. One patch, `friend-linux-words-rl459.patch` (Tools' files only: `tools/desktop-package.mjs`, `tools/desktop-package-selftest.mjs`; it applies on today's tree). Frozen until you commit it.

- `FRIEND_LINUX_LINES` now equals the page's code block word for word: the flake line `nix run nixpkgs#steam-run-free -- ./orb-combat-ex.x86_64` first, then "Or, without flakes, run:" and the `nix-shell` line, the registry note, the MESA-LOADER / libGL error line (with any user or folder name taken out), the graphics-driver line, and the rest. It was regenerated from the page, not typed.
- The self-test already reads the page, so that check passes again; it also holds that the flake line comes before the `nix-shell` line, that "without flakes" is there, and that the registry note and the MESA-LOADER line are in the README.
- Checked on a clean clone with Legal's two changed pages copied in: package self-test 272 ok, data job 45/45. The workflow `linux-start-check.yml` already tests the flake line first and the `nix-shell` line second, unchanged.
