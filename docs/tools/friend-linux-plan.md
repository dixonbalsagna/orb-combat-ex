# The friend's copy for Linux and NixOS (Tools' plan, 2026-12-20)

For the EP, on Orb's note of 20 December evening (`docs/ep/reviews/orb-lan-playtest-2026-12-20.md`, last section): a second outside tester on Linux, "maximum compatibility" (NixOS is the hard case, so it is the one planned for). **Status, 2026-12-20 late:** Park A has landed; Legal's Linux rows are in (RL-452 to RL-457: `friend-readme-words-linux.md`, PW-7L), and the code now holds them (`friend-linux-words`, parked). Their answers to section 6: no "ask Orb" line for the `steam-run-free` command; **no `shell.nix` is shipped** (if one ever is, it must be named `shell.nix`, only name libraries and start the program, and any bundled library needs its licence text and source link in NOTICES first); the checksum goes in a message, not the package; the friend's Linux copy has no home-network (LAN) mode; no document names a person's distribution or machine. The rest of this page is the plan as first written. A plan only: nothing here is built or run. Made with AI assistance. Read with `friend-part2-plan.md` and `friend-read-windows.md`.

**What I measured, and what I could not.** Measured here: the Linux export template (4.7.2, `linux_release.x86_64`, 73.5 MB) needs **glibc 2.28 or newer** (the highest versioned symbol in it is `GLIBC_2.28`), asks for no `libstdc++`, and opens these libraries by name when it runs: libGL, libEGL, libGLESv2, libvulkan, libX11, libXcursor, libXext, libXi, libXinerama, libXrandr, libXrender, libxkbcommon, libwayland-client, libwayland-cursor, libwayland-egl, libdecor-0, libasound, libpulse, libspeechd, libudev, libdbus-1, libfontconfig. So the program is built old enough for any distro of the last six years (Debian 10, Ubuntu 20.04, RHEL 8 and newer), **and we do not compile it**: the template is Godot's. Not measured: the webrtc add-on's Linux library (I do not have its zip on this PC; step 3 measures it in CI), and anything that needs a NixOS machine or a graphics card. No one on the team has NixOS, so every NixOS statement below is from the sources listed at the end or reasoning, and is marked **unverified**.

## 1. The friend preset gains Linux

Today `friendRefusals` refuses Linux and the friend's default is Windows. The change (a park of the same shape as `friend-part2-words`):

- **Platforms.** `--platform linux` allowed for the friend; `--platform all` = Windows, Mac and Linux from one command (`both` stays Windows and Mac). Each platform's words are read before anything is built. The Linux package is a `.tar.gz` (`tools/lib/targz.mjs` keeps the program's executable bit), named `orb-combat-ex-friend-linux-x86_64.tar.gz`, program `orb-combat-ex.x86_64`, exported by the existing "Linux" preset with the same music exclusion, list, lock and pack-hash record as the others.
- **The words need Legal first (RL-430 and RL-443 covered a Mac and Windows only).** Linux needs its own replacements: "your own computer" and no Steam Deck (the testers' Linux run steps say "On a Steam Deck, add it to Steam", which a friend's copy must drop), the Linux run steps for a friend, and a Linux version of the online privacy block (**PW-7 names Windows' firewall prompt**; a Linux copy needs its own wording, and NixOS's own firewall is on by default). The NixOS commands in step 2 are things the tester pastes into a terminal: Legal decides if they need the same "ask Orb first" line the Mac's Terminal step has.
- **One friend, two friends.** The checklist and plan say "one named adult friend". A second person on another system needs Legal's read that a second copy, with its own build record, fits the same terms.
- **Nobody here can start the Linux program.** This PC is Windows, so the build record will say, as the Mac's does, that it was not played here; a Linux runner proves it starts (step 5 and the glibc and container checks below).

## 2. NixOS: the most robust way that works as sent

**Why a stock export fails on NixOS.** The program is an ordinary dynamically linked program: it names `/lib64/ld-linux-x86-64.so.2` as its loader and finds libraries in the usual folders. NixOS has neither, so the tester sees "cannot execute: required file not found". This is the known case, and the NixOS wiki's Godot page and several forum threads give the same answer: run it inside a compatibility environment (sources below).

**Options, ranked.**

| | What the tester does | Fits "as sent"? | Risk |
| :--- | :--- | :--- | :--- |
| **A. `steam-run-free` (recommended)** | one line in the unpacked folder: `nix-shell -p steam-run-free --run "steam-run ./orb-combat-ex.x86_64"` (a flake user: `nix run nixpkgs#steam-run-free -- ./orb-combat-ex.x86_64`) | Yes. No file added to the package, no system setting, nothing installed (nix-shell gives it for that run). The program is byte-for-byte the one whose checksum and pack hash we record | `steam-run-free` is a newer nixpkgs attribute (I could not confirm from which release; a plain `steam-run` pulls the Steam client and needs unfree packages allowed). A tester on an older channel needs `NIXPKGS_ALLOW_UNFREE=1 nix-shell --impure -p steam-run --run "steam-run ./orb-combat-ex.x86_64"`; the README carries both lines. **Unverified:** that `steam-run-free` runs a Godot export with graphics on a real NixOS |
| B. `nix-ld` | a system setting (`programs.nix-ld.enable = true` and the libraries), a rebuild as root | No: the tester must change their system | their system, their call; mention as a note only |
| C. A `shell.nix` we ship (a `buildFHSEnv` with the X11, Wayland, GL, audio libraries) | `nix-shell shell.nix` | Partly: a **file the package does not hold today**. RL-320 refuses any script beside the program, and the NixOS file is code the tester runs. Needs a Legal exception like the network kit's | more control over the library list; more to get wrong without a NixOS machine to test on |
| D. Patch the program (`patchelf` to Nix's loader) | nothing | No, and it breaks what we promise: the pack is appended inside the program (RL-320 allows no separate pack), and the checksum we record would no longer be the sent file's | breaks the pack; rejected |
| E. Bundle our own libc and libraries and start through a bundled loader | a launcher script | No: a launcher script is a file, and a bundled old libc cannot load the host's newer graphics drivers | breaks GL; rejected |

**Recommendation:** A, in the README, with C kept in reserve if Legal allows a text file and a NixOS machine is available to try it on. The one-line command is what Orb said he wants: the fewest steps.

**The README's NixOS block** (Legal's words; this is the content): the line for a current channel; the line for an older channel; "if it shows a window but the picture is black or it will not draw, run the same line with `--rendering-driver opengl3`"; "on a Wayland desktop, if the window does not appear, add `--display-driver x11`"; "if NixOS says the graphics driver is missing, your configuration needs `hardware.graphics.enable = true`" (older channels: `hardware.opengl.enable`). **Unverified:** each of those four troubleshooting lines on real NixOS. The two engine flags do work on our locked build: the Linux reading kit already starts the program with `--display-driver x11 --rendering-driver opengl3`.

**What I can test without a NixOS machine** (a Linux CI job, free on the public repository):

1. **The glibc floor.** Start the exported program headless (`--headless --fixed-fps 60 -- --seed=4 --frames=2400 --bench`, the same match as every other program) inside an **AlmaLinux 8 or Debian 10 container** (glibc 2.28), and print the same gameplay hash as the project's. A real proof the program starts on an old distribution.
2. **The NixOS failure and its fix, in a container with no standard loader.** The official `nixos/nix` image holds only Nix's own files, so a stock ELF fails there exactly as on NixOS (the negative control: the program must fail to start), and then `nix-shell -p steam-run-free --run "steam-run ./orb-combat-ex.x86_64 --headless ..."` must print the same hash. It needs the container to allow user namespaces (`--privileged`); a hosted runner does. **This is the closest to NixOS I can get**, and it proves the loader and library search, headless. It does not prove graphics, sound, Wayland or a real GPU's driver path: those remain unverified until someone starts it on NixOS.
3. **Graphics under that same container**, a second step: a hidden X screen plus Mesa's software GL in the container, the program started with a window through `steam-run`. Worth trying; may fail for reasons that are the container's and not NixOS's.

## 3. The webrtc add-on's Linux library in the package manifest

`tools/webrtc.mjs` already takes `libwebrtc_native.linux.template_release.x86_64.so` for a Linux target. What the friend's Linux package needs, as for the Windows `.dll` and the Mac framework (part 2 step 2):

- the folder manifest (RL-320, `manifestOf` and `extraFileProblems`) allows exactly that `.so` and the `.gdextension` file beside the program for the friend's Linux package, and no other `.so` (today any `.so` is refused as "a script or a program the package does not hold");
- **a real export with the add-on** decides where Godot puts the library for a Linux export, and nobody has done one. **Unverified**, and the same unknown as Windows;
- **the add-on's own glibc floor, and what else it needs** (`libstdc++.so.6` is the usual one): measured by a CI step that unpacks the pinned zip and prints the highest `GLIBC_` and `GLIBCXX_` symbols with `objdump -T`. If it needs a newer glibc than 2.28, the floor of the whole package rises to that, and the README says so. Under `steam-run-free` it also needs the C++ library inside the compatibility environment (unverified);
- the licence texts (RL-428) and the pack-hash line stay as for the others;
- **from Netcode (2026-12-20):** the pinned zip holds the Linux x86_64 `.so`, and it loads inside the game's own process, so it rides along with whatever wrapper starts the game on NixOS (`steam-run-free`, `nix-ld` or `buildFHSEnv`) and needs its **own dependency list** (the `NEEDED` entries and the `GLIBC_`/`GLIBCXX_` versions from `objdump -T` and `readelf -d`) to be inside that environment: the CI step prints both. The webrtc job on ubuntu-24.04 had not reported yet;
- **LAN on NixOS** needs UDP 47100 and 47101 opened to host (NixOS's firewall is on by default): Legal is writing those words, and the friend's copy does not propose LAN (`lan_play` off), so this matters only if the Linux tester is given LAN.

## 4. The browser as a fallback: can it join a desktop host?

**Short answer: probably yes in principle, not today, and it is a different project.** Facts from our own files: the browser already has WebRTC built in and needs no add-on (`docs/net/plans/online-webrtc.md`), but the plan says "Online in the browser is not in this plan", and `NetWebRtc.available()` is **false on the web** by design. Whether a browser peer and a desktop peer connect depends on standard WebRTC, which both follow, so the link itself should work with the same pasted codes. What stands in the way, each of them work for another team:

- **Netcode:** allow the online path on the web (drop the "never on the web" rule), prove a web peer against a desktop peer (the two-process check opens a UDP port, so CI only), and keep the checkpoint hash on the game's thread (the web export has no threads: `variant/thread_support=false`).
- **Does the match hold on a web peer?** The sim is ours (float64, own trig), and `web-parity.yml` checks the web program plays the same match as the headless one. A rollback match between a web and a desktop peer has never run. A web peer's frame rate under rollback is unmeasured.
- **A place to put the page.** The test copy is private (the friend's terms). The public site cannot hold it. Options: a private itch.io page with a key, or the friend running a tiny local web server from a folder (steps, and a terminal). **Legal** must read where the copy lives and what the page says.
- **UI:** the Online cards on the web, with a paste box (a browser's clipboard permission applies).

**Netcode's word (2026-12-20): the web build cannot join a desktop host today, and Netcode is starting the web-versus-native determinism compare, so this tester must not rely on the browser fallback.** My view: worth planning as its own park once Netcode's desktop online path (b) lands and the Linux desktop copy is tried. If NixOS starts with step 2's one line, the browser fallback may never be needed.

## 5. G21 for the Linux program

`linux-reading.yml` exists and already does what RL-302 asks literally: **the job makes its own hidden screen** (Xvfb with a window keeper), presses past the warning with xdotool, records with `--write-movie`, runs the motion check and the analyser, keeps numbers only and deletes the frames. It currently reads a program built with only the testers' edits (the lock and the menu), as a "method proof (not the G21 reading)". For the friend's Linux program it needs, as the Windows workflow has:

1. The program is the one the friend's preset builds: the friend's state of the checkout, the add-on's Linux library in place (after part 2 step 2), the music excluded, the same glibc rules.
2. RL-449's five conditions, in a self-test next to the Windows one: a hosted runner only (`runs-on: ubuntu-24.04`), no remote desktop, tmate or ssh step, the keys limited to the same short list, the pack file-list hash printed and compared with the friend build's record, the warning and picture check printed, every frame deleted, numbers only.
3. RL-451's scene comparison. **Shared with Windows:** a reference run of the browser build of the same commit and match, the match's scenes (about one a second) compared tile by tile, failing on a missing building or beam effect, proved by the controls (buildings hidden, beam effect off, a painted-out block must fail; two reference captures must pass). The comparison tool is platform-free, so it is **one park for both**, and the next thing I plan after the Windows probe.

Cost: a Linux runner is free for the public repository. The last Linux readings took 134 to 223 minutes.

## 6. Order, and what I need from the EP

1. **Legal first:** the Linux friend words (pairs, run steps, PW-7 for Linux), the NixOS block's lines and whether they need the "ask Orb first" line, a second friend under the same terms, and whether a shipped `shell.nix` (option C) could ever be allowed.
2. **Park A (no wait on Legal for the code):** the friend preset takes Linux and `--platform all`; the glibc-2.28 container check and the NixOS-container check as a by-hand workflow (`linux-start-check.yml`, numbers only). I can start these now; the README words wait on Legal.
3. **After Netcode's online path (b) and the add-on pin:** the `.so` in the manifest, the add-on's glibc floor, a real Linux export with it.
4. **With the Windows scene comparison:** G21 for Linux.
5. **Later, Netcode and UI:** the browser fallback, if step 2 does not make it unnecessary.

**Questions** (answered 2026-12-20: Park A was started; the tester's channel and graphics are not asked for or written down, RL-458). Everything marked unverified above comes down to **one start on a real NixOS machine**: the tester's own first run, with a short report, is the proof, and the README should ask for it.

## Sources

- NixOS wiki, Godot: https://wiki.nixos.org/wiki/Godot (suggests steam-run for an exported project)
- NixOS Discourse, Godot export ldd not found: https://discourse.nixos.org/t/godot-export-will-not-run-ldd-x-not-found/13375
- Godot forum, running an exported project on NixOS: https://forum.godotengine.org/t/running-exported-project-on-nixos/57619
- NixOS Discourse, `steam-run` against `steam-run-free`: https://discourse.nixos.org/t/what-is-the-difference-between-steam-run-and-steam-run-free/63111
- NixOS wiki, nix-ld: https://wiki.nixos.org/wiki/Nix-ld
- Godot docs, compiling for Linux (older toolchain, better compatibility): https://docs.godotengine.org/en/4.4/contributing/development/compiling/compiling_for_linuxbsd.html
- webrtc-native releases: https://github.com/godotengine/webrtc-native/releases

## 7. Flakes and integrated Intel graphics under `steam-run-free` (added 2026-12-20, from the EP's facts; platform facts only)

**Flakes.** A NixOS system that uses flakes has `nix run` available, so the **flake line should be the README's first NixOS line** (`nix run nixpkgs#steam-run-free -- ./orb-combat-ex.x86_64`) and the `nix-shell` line second. The README's words are Legal's (`friend-readme-words-linux.md` has them the other way round today), so the swap is Legal's; the code then follows and the self-test, which reads Legal's page, holds it. `linux-start-check.yml` already tests the flake line first and the `nix-shell` line second. One thing to say: `nixpkgs#` is resolved through the user's own flake registry, so the environment is built from whatever nixpkgs that names. If it is the same nixpkgs as the system's, the libraries match the host's graphics drivers (the best case); if it is the registry's default and the system pins another, they may not.

**Mesa's Intel driver (iris), Compatibility renderer.** What I can say:

- The game needs OpenGL 3.3. Recent Intel integrated graphics under Mesa's `iris` driver offers 4.6, so the floor is met with a wide margin. Nothing in the game's renderer needs more.
- The program opens `libGL`, `libEGL`, `libX11` and the Wayland libraries **by name when it starts** (measured on the template). Under `steam-run-free` those names resolve to what the compatibility environment holds; a real GPU's driver is the host's, which NixOS puts in `/run/opengl-driver` when `hardware.graphics.enable = true` (older: `hardware.opengl.enable`).
- **The usual catch** is the driver path from the host into the environment. Sources: nixpkgs removed the old `LD_LIBRARY_PATH` setting from `buildFHSEnv` (it was a Steam hack), and the typical failure prints `libGL error: MESA-LOADER: failed to open iris (search paths /run/opengl-driver/lib/dri)`, which means the environment's GL library could not load the host's driver, usually from a version mismatch between the two. Mesa is more tolerant of this than a proprietary driver, but it is not immune.
- **I cannot confirm it needs nothing extra.** It is unverified until one real start: the CI probe only says whether the environment brings a GL stack of its own (software Mesa), not what a real GPU does.
- **What the troubleshooting line should say** (Legal's to word): if the window stays black, or the program prints a line naming `MESA-LOADER` or `libGL error`, the friend copies that whole line to Orb and changes nothing on their system. Legal's existing two engine options stay (`--display-driver x11` first: it goes through the older GLX path, which is the better-trodden one on NixOS; then `--rendering-driver opengl3`). The missing-driver line (a system setting that is the friend's own choice) already covers `hardware.graphics.enable`.
