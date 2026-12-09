# Park: the export guard (Tools, 2026-12-07)

`export-guard.patch` (sha1 f3e02240a1ae), base f27e3e6eb. 21 files; applies on HEAD, and in either order with `capture-owner`; no CR.

## The trap, reproduced

Every export writes its settings through `<temp>/tmpproject.binary`. I made that path unwritable (a folder of that name) and exported a tiny project: **exit 0**, a pack of normal shape whose `project.binary` is **0 bytes**. The log carries "Couldn't save project.binary" and "Can't open file from path .../tmpproject.binary". The game cannot start from such a pack.

## What the patch does

| Where | What |
| :--- | :--- |
| `tools/godot-run.sh` | every export gets its own `TEMP`, `TMP` and `TMPDIR` (under the session's run data folder; empty afterwards) |
| `tools/lib/export-guard.mjs` (new) | the same for tools that start the engine themselves; reads the export log and the pack's own directory (missing pack, cut short, no or empty `project.binary`) |
| `capture-web.mjs`, `run-pixels.mjs`, `tools/machine/capture.mjs` | refuse a broken `--dir` before any browser starts: BROKEN EXPORT, exit 2. This also catches an export made any other way |
| `check-clip`, `match-flash-read`, `interim-run.sh`, `preview`, `stack-preview`, `trial-web`, `site-pin`, `desktop-local-build`, `crash-check`, `restart-program-check` | own temp folder for the export, and the result checked |
| `check-clip` | refuses at once with no owner: set `MERIDIAN_SESSION` or pass `--session <title>`. Its default output folder is now one per session |
| `ci.yml` | one step: the guard's self-test |
| `docs/tools/godot-launcher.md` | a short section |

## Tested

| Run | Result |
| :--- | :--- |
| `tools/lib/export-guard-selftest.mjs` (new) | 22 of 22 |
| `godot-export-check.mjs --require` (the engine, tiny project), with a new case where the shared temp folder cannot take `tmpproject.binary` | all ok |
| The guard on the broken export, and on the real game's export of d493a7f1 | refused; passed |
| The log check on 32 kept real export logs | no false alarm |
| The 65 self-tests the workflows name | 63 passed in the loop. `preview-selftest` ran past my 250 s limit there and passed alone (186 checks). `linux-usb-kit-selftest` also ran past it and was not re-run; it imports nothing this changes |
| `check-workflows`, `check-workflow-paths`, `check-workflow-shell`, `ci-budgets-check`, `lint-godot-launch` | ok |

No browser capture was run: the refusals happen before one starts.

## Not covered

- `sim/core/tools/web_parity.mjs` (Simulation) and `net/tools/lan_kit.mjs` (Netcode) start the engine themselves. Each needs `env: tempEnv()` on its export line.
- A script of a session's own that calls the engine directly. Exports go through `godot-run.sh`.
- A desktop program with its pack inside is judged by the log only.
- The launcher itself still names a capture `nosession` for other callers until `capture-owner` lands.
