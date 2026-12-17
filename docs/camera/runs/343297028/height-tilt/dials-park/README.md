# height-tilt-dials: the two dev keys and the trial row for Camera's height tilt (Tools, 2026-12-17)

The EP's brief, grants for `docs/camera/pending/height-tilt/`. A park, **frozen once reported**. It lands after Camera's lead-room re-cut and after `height-tilt.patch` (the trial row needs `pieces.heightTilt` in `data/camera/swing.json`). Built on 649279c16 with `lead-room.patch` and `height-tilt.patch` applied; my three patches touch none of their files, and each applies to main as it stands.

## What Orb gets (plain words, for the page)

Two more dials, same as the other three (a press goes to the next step, Shift goes back, the step shows in yellow, F3 lists all five, a report names any dial off its start):

| Press | What it changes | Steps |
| :--- | :--- | :--- |
| **Ctrl + F5** | Flying up: how much ground the picture keeps along the bottom | more ground (about a fifth of the picture) / **about a sixth, where it starts** / less ground (about a tenth, and it tips less) |
| **Ctrl + F4** | Flying up: the most the picture may tip down | 12 degrees / **15 degrees, where it starts** / 22.5 degrees (ground stays in the picture much higher up) |

Under the hood: `SplitRig.ht_horizon` 0.80, 0.85, 0.90 and `SplitRig.ht_cap` 12, 15, 22.5. They do something only while the height tilt is on, and the trial row below puts it on in Orb's state. Both only change the picture, so neither flashes or cuts and both work with Reduce flashing on.

**Which keys, and why.** Every F key with Ctrl was taken except **Ctrl+F5**. F1 is the how-to card, Alt keys stop under Reduce flashing, Shift means "back". So the cap takes **Ctrl+F4**, which today only did what F4 does (the feed): F4 alone is unchanged. If the EP wants another key, it is two words in `dev_dials.gd` `press` and `data/dev/dials.json`.

## Files (apply in this order, one commit with the tilt)

| Patch | Files | Owner / grant |
| :--- | :--- | :--- |
| `tools.patch` | `data/dev/dials.json` (two dials), `tools/schemas/dev-dials.schema.json` (the two, required), `tools/fixtures/cases.json` (2 cases), `docs/tools/dev-dials.md`, `tools/trial-switches.json` (row `height_tilt`: `data/camera/swing.json` `pieces.heightTilt` false to true) | **Tools** |
| `grant-rendering.patch` | `render/core/dev_dials.gd` (five dials; a step's number is read by key: widths, mode, value, degrees), `render/core/hud.gd` (two lines in the key list, one const), `render/tools/dev_keys_check.gd` (the camera-dial loop starts from each dial's own start step; four rows, two keys-off presses) | **Rendering** grant: the brief names `dev_dials.gd`; `hud.gd` and `dev_keys_check.gd` are one line and one loop beside it |
| `grant-netcode.patch` | `net/tools/trial.gd`: `height_tilt` in `NOT_SIM` (a camera piece, nothing a match runs, like `pile_on_calm`) | **Netcode** grant: Netcode's trial setup line; without it `trial-switches.mjs --check` fails |

    git -c core.autocrlf=false apply docs/tools/pending/height-tilt-dials/tools.patch
    git -c core.autocrlf=false apply docs/tools/pending/height-tilt-dials/grant-rendering.patch
    git -c core.autocrlf=false apply docs/tools/pending/height-tilt-dials/grant-netcode.patch

**The schema line (the brief's item 3) is already in `height-tilt.patch`**: `tools/schemas/camera-swing.schema.json` gains `"heightTilt": { "type": "boolean" }`. Nothing more is needed there, only the EP's word that Tools' schema file may take it.

## Checked (scratch tree: 649279c16 + lead-room + height-tilt + these three)

- `render/tools/dev_keys_check.gd`, headless, below normal priority: **74 rows, 0 failed**, exit 0 (rows for Ctrl+F5 and Ctrl+F4 in both Reduce flashing states: steps 3, 1, 2 from the start 2, and the rig's `ht_horizon` and `ht_cap` follow; with the keys off, five presses change nothing).
- Negative control: the cap's third step edited to 20 degrees in the data: the check fails exactly the two cap rows (74 rows, 2 failed, exit 1). Restored.
- `node tools/validate.js`: 0 errors; its self-test 10599 of 10599 (two new cases: horizon value 1.2 and cap degrees 0 are refused).
- `trial-switches-selftest` ok (17); `trial-switches.mjs --check`: 23 rows fit and Netcode's setup knows each; with `net/tools/trial.gd` unpatched it fails naming `height_tilt`. `orb-state.mjs --self-test` ok (11).
- `check-scripts-table --check`: 0 unreviewed (no new script). `check-workflows`: ok. No CI change needed (dev_keys_check and the trial checks already run).
- All three patches have 0 CR bytes and `git apply --check` passes on the shared tree.
- Not run: the full CI, the tilt's own checks (Camera's), a build, the trial build's read-back of the new row.

## Notes

- The five dials' first sentence in `main.gd` line 132 ("three dials (F5, F12, Ctrl+F12)") and the docs comment in `dev_keys_check.gd`'s opening are Rendering's; `dev_keys_check.gd`'s header is updated, `main.gd`'s one comment is left (a comment, not worth a grant).
- `dev_dials.gd` needs the new dials in `data/dev/dials.json` (it refuses a file that lacks a name in `NAMES`), so `tools.patch` and `grant-rendering.patch` land together.
- Orb's page `docs/ep/proposals/play-this-*.md` lists the dials; the EP's next page needs the two rows above.

## Re-made 2026-12-17 (the EP's word: calm-sweep lands first)
`grant-netcode.patch` is re-made on top of `calm_sweep`: its one `NOT_SIM` hunk in `net/tools/trial.gd` now reads `"pile_on_calm", "calm_sweep", "height_tilt", "planet_map"`. It applies after docs/tools/pending/calm-sweep-trial/grant-netcode.patch (checked in a scratch clone; it no longer applies without it). `tools.patch` and `grant-rendering.patch` still apply on that tree unchanged. Not checked: Camera's own `docs/camera/pending/height-tilt/height-tilt.patch` no longer applies on top of calm-sweep (camera_params.gd, split_rig.gd), which is Camera's re-cut, so the full `trial-switches.mjs --check` can't pass until it is re-made.
