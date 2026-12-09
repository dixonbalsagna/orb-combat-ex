# Web parity's export gets a temp folder of its own (Simulation, 2026-12-09)

This was the EP's brief, against main f0824e807. Tools' export guard (`docs/tools/runs/export-guard-landing/export-guard-README.md`) names this script under "Not covered".

`web_parity.mjs` starts the engine itself. Before this change, its web export shared `<temp>/tmpproject.binary` with any other export running at the time. An export that can't open that file still exits 0, and its pack can't start.

## The patches

| Patch | sha1 | Owner | What |
| :-- | :-- | :-- | :-- |
| `web-parity-tempenv.patch` | 1fe00252f7c63e749db959eba6740efbcccc0ccb | Simulation | `sim/core/tools/web_parity.mjs` (below) |
| `grant-tools-web-parity-paths.patch` | 91fc6c99210ba5bf524dbc35ef69e5bd9839bdbd | **Tools** (a grant) | `.github/workflows/web-parity.yml`: `tools/lib/export-guard.mjs` added to both path lists, so a change to the guard runs web parity again. Optional, but without it the guard can change unseen. |
| `web-parity-doc.patch` | 927fa5fe1317f5ea53eae3641ecffc257d596cbc | Simulation | `docs/architecture/web-parity.md`, step 3: the same, in a sentence |

Each applies to main f0824e807 on its own. None has a CR. None touches the hash or anything the game runs.

`web_parity.mjs` changes in three places:

- **`run()`** takes an `env` option and passes it to `spawnSync` (`opts.env || process.env`).
- **The export line** runs with `env: tempEnv(process.env, WORK)`: its own TEMP, TMP and TMPDIR, in a new folder under the run's work folder. The folder is removed when the export ends, whatever happened.
- **After the export,** `exportProblems(index.html, the export's log)` checks the log's lines and the pack itself. If it finds anything, the run stops with the guard's `refusal()` before any browser starts. An exit 0 is no longer taken as proof.

The header's step 3 says the same.

## Proof

Records are in `docs/sim/runs/f0824e807/web-parity-tempenv/`.

- **The full run.** `web_parity.mjs` ran on a scratch git copy of f0824e807 plus the patch (it archives that copy's HEAD). `APPDATA` was moved first through the launcher's `--print-env` into a new data folder. The browser went through Tools' launcher with a session-named profile.
  - It passed: 45 golden keys identical to `golden.json` natively and on the web, and 8 extras identical native and web.
  - The run took 676 s: import 26 s, native probe 312 s, export 20 s, web 301 s.
- **The export's temp folder.** A watcher saw the export's own folder (`export-tmp-…`) under the work folder for the 20 s of the export. None was left after.
- **The engine reads it.** Godot's own `OS.get_temp_dir()`, from a two-second scratch probe:
  - Started plainly, it gives the shared Temp folder.
  - Started with `tempEnv()` (the same call the export line now makes), it gives the new `export-tmp-…` folder.
- **The self-test,** the line CI runs: `node sim/core/tools/web_parity.mjs --self-test` gives 12 checks ok.
- **CI.** `web-parity.yml` runs the full tool on Ubuntu when `sim/**` changes, so landing this runs it there too. `tempEnv` sets TMPDIR for Linux.
