# The online add-on, fetched by the build (Tools, 2026-12-20)

The EP's brief, from Legal's RL-436 and Netcode's plan (`docs/net/plans/online-webrtc.md`, sections 5 and 6). Nothing of the add-on is committed.

`git -c core.autocrlf=false apply docs/tools/pending/webrtc-fetch/webrtc-fetch.patch` (0 CR bytes; on 2189c9d1d).

## What it holds

| File | What |
| :--- | :--- |
| `tools/webrtc.mjs` (new) | `unpack <tree> --targets windows,macos,linux [--zip <file>]`: the pinned address, size and sha256, checked before anything is read. It refuses this repository on a PC |
| `tools/webrtc-licenses.txt` (new) | **all eight** licence texts in full: the zip's seven, and godot-cpp's LICENSE.md from commit 507ed9d8. Each is pinned by sha256 |
| `tools/webrtc_load_check.gd` (new) | the add-on's class is there after unpacking, absent before. No connection, no socket |
| `.github/workflows/ci.yml` | new job `webrtc` (in `deploy.needs`): control, fetch, import, load. It uploads nothing. The self-test joins the data job |
| `tools/ci-budgets.json` | the job's row (limit 15, budget 10, about 3 expected) |
| `tools/desktop-local-build.mjs` | `--audience friend`: fetches into the scratch copy **only when the friend list's `online` is set** (it is null today). `--webrtc-zip <file>` uses a copy on this PC, checked the same way |
| `.gitignore` | `addons/webrtc_native/` |

`webrtc-licenses.txt` holds all eight, not only godot-cpp's, because Legal wants every full text in NOTICES.txt and the friend's words already read that file.

## What is unpacked (14 files, 17 MB of 92)

Each target's release library, **this machine's debug library**, the `.gdextension`, and eight licence files beside them, so no copy of the folder is without its licences.

The debug library is new against the plans: the Godot that imports, exports and runs checks is a debug build and loads `template_debug`. So CI takes Linux debug, and a Mac build made on Windows takes Windows debug. It never goes into a package.

## Checked

- The self-test (31 checks: wrong size, wrong sha256, longer or cut or failed download, a changed licence, this repository refused, nothing written on any refusal).
- The real zip, from the EP's copy with `--zip`: size and sha256 pass, all seven licence files equal the committed texts, the 14 files come out.
- The load check's control, both ways, without the add-on.
- Workflow checks, ci-budgets, check-scripts, the desktop tools' self-tests, the content screen, the data job (42/42). It applies with `enet-stall-ci` and `walls-ci`.

**Not run:** the download itself, and loading the library. CI's `webrtc` job is the first run of both; nothing downloaded was executed on Orb's PC.

## Not in this park

- **Netcode's (c):** its two-peer run joins the `webrtc` job, after "The add-on loads". The job already has the Linux library.
- **The friend preset, part 2,** with Netcode's online path: `net/` packed, the list's `online`, RL-430's word pairs, and the package's manifest allowing the Windows dll beside the program and the Mac framework inside the app. Until then the package check refuses those files, on purpose. A real export with the add-on has not been made.
