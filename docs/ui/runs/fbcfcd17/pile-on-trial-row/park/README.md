# pile-on-trial-row: pile_on_teaching turns ON in Orb's state (UI, 2026-12-18; the EP's brief after behind-hold)

Legal's RL-413 conditions for Orb's copy are met: the plate shows the stage words, QA proved the page's lines, and the behind-you hint holds for a second. This is the trial row and its Netcode entry: **a grant patch, nothing of UI's own.**

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `grant-tools-netcode-trial-row.patch` | 183f17a6c4ce | **Tools':** `tools/trial-switches.json` (a row `pile_on_teaching`, after `ground_cracks`: `ui/data/features.json` `features.pile_on_teaching`, false to true). **Netcode's:** `net/tools/trial.gd` (`pile_on_teaching` in NOT_SIM, with a line saying why: it is read by `ui/` alone, from the sim's own state and cues, and a match runs none of it) |

## What it does
Orb's trial build (`node tools/desktop-local-build.mjs --trial`) gets the Pile-On page, the legend and Controls page without the grab and the beam, and the "Behind you. Dodge or guard." line, ON. Main stays off, and a testers' package is exactly main (the friends' guide re-count waits for the package, as the EP said).

## Checks
- `node tools/trial-switches.mjs --check` on the patched tree: **trial switches ok: 35 row(s)** fit the tree and Netcode's trial setup knows each (34 before).
- The data job (CI's 41 steps, scratch tree with no .git): identical results on the patched tree and on main (5 fail on both, an artefact of the scratch tree).

## Apply
`git apply grant-tools-netcode-trial-row.patch` on main (cut on `f8e0bbe03`).
