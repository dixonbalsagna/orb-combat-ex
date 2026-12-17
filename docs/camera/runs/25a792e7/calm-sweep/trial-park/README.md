# Trial row: calm_sweep (Tools, 2026-12-17)

The EP's brief: turn `data/camera/swing.json` `pieces.calmSweep` on in Orb's copy (Camera's dive governor, docs/camera/pending/calm-sweep/), which fixes a flash failure that is in Orb's copy today.

Apply **after** `docs/camera/pending/calm-sweep/calm-sweep.patch` (the row's data key does not exist before it), the two files in this order:
1. `tools.patch`: `tools/trial-switches.json`, a row `calm_sweep` (owner Camera; its plain-words line says what Orb sees: the picture eases back in a fast up-and-down fight near the ground; one player only), `pieces.calmSweep` false to true.
2. `grant-netcode.patch` (**Netcode's line**, `net/tools/trial.gd`, needs the EP's grant): `"calm_sweep"` in `NOT_SIM`, as for height_tilt: a picture-only piece read by `render/camera/split_rig.gd`, nothing in sim/ or net/. Without it `tools/trial-switches.mjs --check` fails ("net/tools/trial.gd does not know it").

Checked in a scratch clone of main 668ff5dac with calm-sweep.patch applied: `trial-switches.mjs --check` ok (24 rows; fails without the trial.gd line, as it should); `validate.js` 0 errors; `validate.js --self-test` 10609 of 10609. Both patches `git apply --check` on the shared tree (0 CR bytes). Content screen 0. Not run: the Godot checks (no sim reads this switch) and a build.

Conflict to know: the height-tilt park's `grant-netcode.patch` edits the same `NOT_SIM` line in `net/tools/trial.gd`, so whichever lands second needs its line re-made (one word added to the same array); I will redo it on the EP's word. The two `tools.patch` hunks do not overlap in the rows list unless both are appended at the end; this one is appended after `rest_swing`.
