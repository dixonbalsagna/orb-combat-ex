# Linux start check, first run: most of it passed; one container fix (Tools, 2026-12-20)

Run 50692436139 (commit 17e5eeb55, 9 minutes, free on a standard runner). **What it proved:**

| Step | Result |
| :--- | :--- |
| The glibc the program needs | **at most 2.28** (the job fails above it; it passed) |
| The project's bench and the exported Linux program's on the runner | same hash, `8f4c1b43534b1fa6` at tick 2400 |
| AlmaLinux 8 container (glibc 2.28) and Ubuntu 20.04 container (2.31) | both start the exported program headless and print the same hash |
| **The control**, the official `nixos/nix` container | the stock program fails exactly as on NixOS: **`cannot execute: required file not found`** (exit 127) |
| The fix, `steam-run-free` by the flake line | **failed in the container**, not in the program: `bwrap: Can't find source path /etc/zoneinfo: No such file or directory` |

The first four are the proof Orb asked for ("must start on ordinary distros, built old enough") and the control reproduces the NixOS failure. The last is the container's: the `steam-run` sandbox binds folders a NixOS system has (here `/etc/zoneinfo`) and the `nixos/nix` image does not. `steam-run-free` itself downloaded and built (the cache gave the environment; the failure came at starting its sandbox). The `nix-shell` line and the probe were skipped because the step before failed.

**The fix:** a small helper the container runs (written to a file, mounted read-only): it runs the README line, and if the sandbox says `Can't find source path X`, it makes X empty and tries again, at most 8 times, and the log says which folders it made. It runs only the three lines (flake, nix-shell with the named channel, the probe). Tested locally with a stand-in command (a missing folder is made and the second try passes; any other failure is passed through with its exit code). The self-test now holds the helper (15 checks): the mounts are the program folder and the helper only, read-only; every privileged run is a helper run; the helper only makes folders for that one message, at most 8 times, runs nothing but the three lines.

Patch `linux-start-check-fix1.patch` (`linux-start-check.yml`, its self-test; applies on today's tree; 0 CR bytes by node count). Checked: data job, self-test 15, `check-workflows`, `check-workflow-shell`, launch lint, `sh -n` of the helper. Not run on a runner: the next dispatch after you commit and push. If a second missing folder or a different `bwrap` message appears, the log shows it, and it is a round, not a surprise.
