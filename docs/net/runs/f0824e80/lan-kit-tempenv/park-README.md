# lan-kit-tempenv: the LAN kit's export gets its own temp folder (Netcode, 2026-12-09)

**The EP's brief:** `net/tools/lan_kit.mjs`'s export line runs with the export guard's temp environment, so a LAN kit export can't silently fail on the shared temp folder.
- `docs/tools/runs/export-guard-landing/export-guard-README.md`, "Not covered", names this line.
- The trap, in `tools/lib/export-guard.mjs`: two exports sharing `<temp>/tmpproject.binary` can exit 0 with a pack whose `project.binary` is empty, and the game never starts.

**Where it is parked:** the brief said `docs/netcode/pending/`. That folder doesn't exist in the repository; Netcode's parks live in `docs/net/pending/`, so it's here.

| Patch | Owner | sha1 | Files |
| :--- | :--- | :--- | ---: |
| `lan-kit-tempenv.patch` | Netcode (`net/tools/lan_kit.mjs`) | `177e373da39a` | 1 |

**How to apply:** on main `f0824e807`, with `git -c core.autocrlf=false apply`. It has no CRLF.

**What it changes:**
- It imports `tempEnv` from `../../tools/lib/export-guard.mjs`. Importing it runs nothing, because the guard's command-line block runs only when it is the script started.
- `run(cmd, args, opts = {})` passes its options to `spawnSync`.
- The export line passes `{ env: tempEnv() }`: the caller's environment with TEMP, TMP and TMPDIR in a new `export-tmp-*` folder of the export's own.
- The import line, the lock and everything else are as they were.

**Checks** (`docs/net/runs/f0824e80/lan-kit-tempenv/`), on a scratch archive of `f0824e807` with the patch:
- **The full kit run.** The kit was started under `eval "$(bash tools/godot-run.sh --print-env)"` with a fresh `ORB_RUN_DATA`, below normal, so APPDATA was a scratch folder and the export templates were hard-linked there.
  - It ran the import, then the export with `tempEnv()`, and exited 0 in 32 s.
  - The program `orb-combat-lan.exe` is 121.5 MB.
  - `node tools/lib/export-guard.mjs <program> --log <the run's output>` says `export ok`. The pack is embedded, so it is judged by the log.
  - One Godot process at a time: 2 in all.
- **Its own temp folder:** an `export-tmp-*` folder was made at the export's minute, and is empty after it, since Godot removes its temp file.
- **APPDATA isolated:**
  - The engine wrote its settings and user data only under the scratch data folder.
  - The real `%APPDATA%\Godot` listing is the same before and after.
  - The real `%LOCALAPPDATA%\Godot` has nothing newer than the run.
  - `--print-env` moves only APPDATA and `XDG_DATA_HOME`, by the launcher's design.
  - The template links were dropped afterwards (`--drop`: 35 files).
- **No real address anywhere.** The kit needs `--host-ip` to be an address of this PC, and it writes that into the folder's shortcuts and note. So the run used a scratch copy of the patched kit (`zz_lan_kit_harness.diff.txt`) whose one change is that this check accepts the project's stand-in `192.168.1.20`. The folder's files hold only `192.168.1.20` and its `192.168.1.0/24` rule. The export step is the kit's own.
- `--no-export` dry run first: the kit's edits to `main.gd` and the rest still fit `f0824e807` (`sim_host.gd` already steps through a NetLan, so it is not patched), exit 0.
- `node net/tools/lan_kit.mjs --self-test` (patched): 6 checks, 0 failed.
- No enet, discovery or addr check. Orb's build (`fdc0ed4d`) was not touched.

**Not in this patch:**
- The export guard's after-export check: `exportProblems` on the program with the export's log. The kit's run uses `stdio: 'inherit'`, so it has no log to hand the guard. Capturing the log would change how the kit prints, so it's a separate change, on the EP's word.
- `tempEnv()` folders are not removed afterwards, as with every caller of the guard.
