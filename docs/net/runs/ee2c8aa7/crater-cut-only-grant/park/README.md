# Netcode's line for World's crater_cut_only (Netcode, 2026-12-18)

**What it's for:** World's park `docs/world/pending/crater-cut-only/` adds the trial row `crater_cut_only` (`data/biomes/craters.json` `globe.cutOnly`: craters only ever cut). `trial-switches --check` fails until `net/tools/trial.gd` knows it, so this lands in the same push as World's patch.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `grant-netcode.patch` | `85658c376778cd5db98be837bdb7964f0459e2a8` | `net/tools/trial.gd`, `docs/net/trial-setup.md` |

It applies on b74a73a41 (World's base) and on main ee2c8aa7c. 0 CRLF.

## What it does

- **A match arm, not Pile-On only.** The store reads the switch in every match, duels and Pile-On alike. So it sits beside `plain_fight`: `"crater_cut_only": craterCutOnly(_held(id, on, WorldCraters.globeCutOnly()))`.
- **`NetTrial.craterCutOnly(on)` sets the data, as a build whose file says so would have it.** It sets both copies:
  - the parsed file's `globe.cutOnly`, which `WorldContact.dataHash` folds in whole while the crater module is on;
  - `WorldCraters.setCutOnly`, which the store reads on every ground read.
- **There's no hash to remake.** `WorldContact.dataHash` is built on every call and names the switch while it's on. So two PCs whose builds differ in it refuse each other at the hello, a one-on-one too.
- **`apply(false)` puts back the data's value**, kept by `_held`.
- **The trial line** says `craters only cut true`, after `plain fight`.
- **`docs/net/trial-setup.md`** has a bullet for it.

## Checked (scratch copies of b74a73a41 + World's patch + this one)

- **`trial-switches --check`:**
  - without this line: "crater_cut_only: net/tools/trial.gd does not know it", exit 1;
  - with it: "38 row(s) fit this tree and Netcode's trial setup knows each";
  - `trial-switches-selftest`: 17 checks ok.
- **Orb's state** (`orb-state.mjs`: 44 keys of 41 rows, 0 wrong; `craters.json` `cutOnly` true):
  - `desync_check --setup=trial --seeds=auto --ticks=720` on lan, its negative control, and on p120: PASS (5 runs, 11 checkpoints each; the control catches its breaks).
  - `rollback_check --setup=trial`, negative control: PASS.
  - `rollback_check --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120`: every hash comparison matches (lan 0 rollbacks, p120 630), but it exits 1 on "sessions leak objects (3388 more)". **That leak is main's own, not this line's or World's:** b74a73a41 alone fails the same way, to the object. See `docs/net/pending/landmarks-leak/`.
- **Main's data**, where only `apply` turns the switch on: the trial line says `craters only cut true`. `desync --setup=trial` on lan: PASS. `rollback --setup=trial`: the same leak, the hashes all match.
- Records: `docs/net/runs/b74a73a4/crater-cut-only-grant/`.

## Not run
- `enet_check` (CI only).
- No trial count of a crater actually cut: the bots' trial matches aren't checked for a crater on a slope. World's `crater_flatten_check` has that.
