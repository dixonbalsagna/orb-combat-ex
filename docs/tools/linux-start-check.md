# Linux start check: glibc 2.28 and NixOS-like containers (Tools, 2026-12-20)

Park A of `friend-linux-plan.md`. **Built and self-tested, not yet run.**

**Run:** GitHub, Actions, **Linux start check (glibc 2.28 and NixOS containers; numbers only)**, Run workflow (by hand only). Inputs: `ref` (a commit on main), `frames` (2400), `channel` (`nixos-unstable`, or `nixos-NN.NN`).

**What it proves, headless, on a free hosted Linux runner:** the friend's Linux program (the friend's state, the Linux preset, release, pack embedded)

1. needs **no more than glibc 2.28** (`objdump -T`; the job fails above it) and prints the loader it names and the libraries it asks for;
2. plays the **same match hash as the project** on the runner, in an **AlmaLinux 8** container (glibc 2.28) and an **Ubuntu 20.04** container (2.31);
3. **fails to start in the official `nixos/nix` container**, which has no standard loader as NixOS has none (the control: if it starts there, the job fails and says the container proves nothing), and then **starts and plays the same hash under `steam-run-free`**, by the flake line (`nix run nixpkgs#steam-run-free -- ./orb-combat-ex.x86_64`) and by the `nix-shell -I nixpkgs=channel:<channel> -p steam-run-free --run "steam-run ./orb-combat-ex.x86_64"` line.

The summary names the image digests, the runner image, the program's checksum and pack hashes, and the minutes the job took. Nothing is uploaded; no port is opened or published; nothing but the exported program is mounted, read-only; `--privileged` is used only by the two `steam-run-free` steps (the compatibility environment needs a user namespace).

**Not proved:** graphics, sound, Wayland or X11, a GPU's driver path (`hardware.graphics.enable`), the tester's own NixOS settings and channel, and the add-on's library (it is not in this program until part 2's step 2). **One real start on NixOS does that**, and the README asks the tester for a short report.

**Held by** `node tools/first-run/linux-start-check-selftest.mjs` (CI's data job): hosted runner, by hand, no remote access, no upload, no published port or writable mount, only the three images, the glibc floor, the control that must fail, one hash everywhere, both README lines tested, inputs checked, actions pinned.

**The friend preset and Linux:** `--audience friend --platform linux` (and `--platform all`: Windows, Mac and Linux) is allowed in code and **refused until Legal's Linux words are in** (`FRIEND_LINUX` in `tools/desktop-package.mjs` is empty): the pairs, the run steps with the NixOS block, and the online privacy block for Linux. When they arrive they go into that constant and the refusal lifts. `friend-state apply` now also excludes the music from the Linux preset.
