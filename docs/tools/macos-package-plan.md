# The friend's copy on a Mac: Tools' plan (2026-12-20)

For the EP's brief: the friend is most likely on a Mac. A plan only: nothing is built. It adds to `friend-copy-plan.md`; the preset, switches, words and music rules are the same. Made with AI assistance.

## What is already there

- **The export templates for macOS are installed** on this PC (`macos.zip`, 4.7.2).
- **The preset exists** (`export_presets.cfg`, "macOS"): universal (Apple silicon and Intel), signed ad-hoc by Godot's built-in signer, no notarization. macOS 11 or newer on Apple silicon, 10.12 or newer on Intel.
- **It has been exported and checked before,** on a Linux runner (`desktop-builds.yml`, last green on 6 December): two-architecture program, signature, pack, notices, lock. **It has never been started on a Mac**, and the export has not been tried from Windows.
- **The words exist:** `desktop-package.mjs` already writes the Mac steps into README.txt (Legal RL-204), with the flashing notice and the AI line.

## The plan

1. **A `macos` platform in `desktop-local-build`,** for the friend and owner audiences. In the scratch copy it turns on the texture setting a universal export needs (`desktop-package.mjs astc`, already written; `project.godot` in the repository is not touched).
2. **The archive** is a `.tar.gz` holding one folder: `Orb Combat EX.app`, README.txt, NOTICES.txt, build_info.json. The writer the Linux package uses sets the executable bit on the program inside the app, which Windows' own zip tools would drop. A Mac opens it with a double click. Files beside the app do not disturb its signature. The check reads the bit back from the archive.
3. **The build record says:** "This program has not been started on a Mac. The friend is the first to open it." unless step 4 runs.
4. **Recommended: let a GitHub Mac runner start it first.** A run by hand only that exports the same commit and preset on an Apple silicon runner (free for a public repository), starts the program with no window, compares its match hash with this PC's, and prints text only. It keeps no file. It is not the friend's file, but it shows that the app starts on Apple silicon at all.

## The hand-run Mac check (built, 2026-12-20)

`.github/workflows/mac-check.yml`, by hand only (Actions, "Mac check (Apple silicon, numbers only)", Run workflow). On a macOS arm64 runner it runs the golden check on ARM, compares the match hash and Netcode's two-processor report with an x86 job's, exports the macOS preset in the friend's state (`tools/friend-state.mjs`), starts the app with no window, reads the switches, lock and music back from its pack, and tries to draw a few seconds of its first screen with the movie writer. It uploads and keeps nothing. It covers checklist row M3. **It is not G21**: that needs the Mac program's drawn frames through a match, read for flashes (RL-429); the draw probe only says whether a runner can draw at all. Not yet run: it is dispatched after it lands.


Without notarization macOS blocks it the first time. From Apple's page and our README:

1. Double-click the downloaded file, then drag **Orb Combat EX** to Applications.
2. Open it. macOS says it cannot check it. Click **Done** (not Move to Trash).
3. **System Settings → Privacy & Security**, scroll to Security, **Open Anyway** (straight after step 2), enter the password.
4. Open it again and click **Open**. Once only.

On macOS 14 and earlier, Control-click → Open also works. The Terminal line in README.txt is the other way.

## Notarization: Orb's call

An Apple Developer Program account costs **US$99 a year**. With it the app opens with the ordinary "downloaded from the internet" question and nothing else, and it can be signed and notarized from Windows with the `rcodesign` tool. **An individual account shows the holder's legal name** as the publisher, which a pseudonym cannot avoid. Recommended: do not buy it for one friend; use the steps above.

## What could stop this

1. **Online play between Orb's PC and an Apple silicon Mac is not proven.** `docs/net/rollback.md`: macOS on ARM is not proven bit-identical, an ARM compiler may round differently, and "the parity gate must run on each before cross-play between them". If the two disagree, the match desyncs. This comes first, and step 4's runner can run it (Netcode and Simulation's checks, Tools' workflow). An Intel Mac does not carry this risk in the same way, and is not proven either.
2. **The flash reading on the program itself (G21)** cannot be taken on a Mac from here. Legal has to say what the gate means for a Mac copy.
3. **The add-on on macOS.** `webrtc-native` goes inside the app and is signed with it. Whether an ad-hoc app loads it is untested; the runner of step 4 can try. If the add-on carries symbolic links, the packing step must keep them.
4. **Unknown until the friend opens it:** how fast the picture runs, a controller, and any macOS question about the local network or incoming connections.

## Needed from others

- **Orb (with row 8):** the friend's chip (Apple or Intel) and macOS version, from "About This Mac"; and whether to pay for notarization.
- **Legal:** G21 for a Mac; the runner in step 4.
- **Netcode, Simulation:** the parity gate on Apple silicon.

**The hash trace** (Simulation's `sim/core/tools/hash_trace.gd`, 2026-12-20) is part of that run: five fixed matches on x86 and on ARM, on main's data and in the friend's state, the gameplay hash every 60 ticks. A difference prints the first differing lines and fails the run at its end.
