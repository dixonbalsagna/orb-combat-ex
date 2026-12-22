# Linux start check: glibc 2.28 and NixOS-like containers (Tools, 2026-12-20)

Park A of `friend-linux-plan.md`. **Built and self-tested, not yet run.**

**Run:** GitHub, Actions, **Linux start check (glibc 2.28 and NixOS containers; numbers only)**, Run workflow (by hand only). Inputs: `ref` (a commit on main), `frames` (2400), `channel` (`nixos-unstable`, or `nixos-NN.NN`).

**What it proves, headless, on a free hosted Linux runner:** the friend's Linux program (the friend's state, the Linux preset, release, pack embedded)

1. needs **no more than glibc 2.28** (`objdump -T`; the job fails above it) and prints the loader it names and the libraries it asks for;
2. plays the **same match hash as the project** on the runner, in an **AlmaLinux 8** container (glibc 2.28) and an **Ubuntu 20.04** container (2.31);
3. **fails to start in the official `nixos/nix` container**, which has no standard loader as NixOS has none (the control: if it starts there, the job fails and says the container proves nothing), and then **starts and plays the same hash under `steam-run-free`**, by the flake line (`nix run nixpkgs#steam-run-free -- ./orb-combat-ex.x86_64`) and by the `nix-shell -I nixpkgs=channel:<channel> -p steam-run-free --run "steam-run ./orb-combat-ex.x86_64"` line.

The summary names the image digests, the runner image, the program's checksum and pack hashes, and the minutes the job took. Nothing is uploaded; no port is opened or published; nothing but the exported program is mounted, read-only; `--privileged` is used only by the two `steam-run-free` steps (the compatibility environment needs a user namespace).

**A probe, not a check** (it may fail without failing the job): the program is started with a window on a virtual screen (`Xvfb`) under `steam-run-free`, with `--display-driver x11 --rendering-driver opengl3`, and the run prints the program's own renderer lines. It answers one question: does the compatibility environment bring a GL stack of its own (software Mesa), or does a real NixOS have to supply it from the host's `/run/opengl-driver`? It says nothing about a real GPU.

**Not proved:** graphics, sound, Wayland or X11, a GPU's driver path (`hardware.graphics.enable`), a NixOS tester's own settings and channel, and the add-on's library (it is not in this program until part 2's step 2). **One real start on NixOS does that**, and the README asks the tester for a short report.

**Held by** `node tools/first-run/linux-start-check-selftest.mjs` (CI's data job): hosted runner, by hand, no remote access, no upload, no published port or writable mount, only the three images, the glibc floor, the control that must fail, one hash everywhere, both README lines tested, inputs checked, actions pinned.

**The friend preset and Linux:** `--audience friend --platform linux` (and `--platform all`: Windows, Mac and Linux) takes Legal's Linux words (RL-453, RL-457: `docs/legal/friend-readme-words-linux.md` and PW-7L, held word for word by the self-test): the part A pairs ("computer"), PW-7L, and the run lines that replace the Steam Deck line, with the one `steam-run-free` command and no file shipped for NixOS. `friend-state apply` excludes the music from the Linux preset, and `friend-state read` and the build record say `lan_play` is not on (the friend's Linux copy has no home-network mode: RL-455).

## A match by keyboard (2026-12-21)

`tools/first-run/reach-match.sh` starts the built program, presses the keys a person would (the mode, the flashing warning, "I understand, start"), lets a match run and presses F9. **The proof is the file the game saves.** It runs on the runner's Ubuntu and under `steam-run-free` in the NixOS container, and `mac-check.yml` runs the same script on Apple silicon, where macOS may refuse scripted keys. It also says whether macOS blocks a copy carrying the download mark, and whether the README's Terminal line clears it. No picture is kept, and nothing here is a flash reading.
