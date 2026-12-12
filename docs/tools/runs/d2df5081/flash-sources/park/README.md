# flash-sources (Tools, 2026-12-12): the list of flash sources against the code

One patch, `flash-sources.patch` (sha1 `210e1bdb2626`, 0 CRLF), for `tools/flash/sources.json` only. Cut on main `d2df50811`; applies alone, or with the Pile-On patches (`docs/tools/pending/pileon-grant/`). Read against the code; Node self-tests only.

| Source | Before | Now | Read in |
| :--- | :--- | :--- | :--- |
| `divider_slam` | under `outside`, "no register ask" | **counted** | `ui/hud/ui_hud.gd` `_slam_scale`: asks once as a slam begins, only with Reduce flashing and Reduced motion off |
| `transform_cut` | counted | **removed** | the transformation's cut goes `_cut_gate("transform")` to VFX's `ask_cut`, which asks `hard_cut`. Nothing asks `transform_cut` |
| `cat_blast`, `far_impact` | missing | missing, **with a note** (`_unbuilt`) to add them with the catastrophe tier | `blast_cloud.gd`, `flash_registry.gd` `ask_cat`; the cue is sent by `SimCata.blastCloud`, which nothing calls |

A log that names a source missing from the list fails `check-log.js`, so the three absent names stay a tripwire.

It changes the required set's hash, as any edit to `sources.json` does: a recorded full-set pass would need a new run (today's record is already behind main).

Checks: `selftest.js` 104, `split-merge-selftest.mjs` 17, `release-pass-selftest.mjs` 133, all passing.
