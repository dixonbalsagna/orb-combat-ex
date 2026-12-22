# ground-workbench: the script and its window row (Tools, 2026-12-21)

Patch: `ground-workbench.patch` (sha1 7a109184). Applies on 8b40aa6ed. The page is `docs/tools/ground-workbench.md`, outside the patch.

| File | What |
| :--- | :--- |
| `tools/ground/workbench.gd` (new) | the staged blows, the determinism check and the contact sheets |
| `tools/machine/window-allow.json` | one row: the script may open a window with `--capture` |

**Landing the row is the approval to open a window with a new tool.** Nothing has been run in a window.

## Run

- `--check`: 65 marks, 0 differing between two runs, 0 blows that left no mark (seed 12345, tier 2; a09ff0120 plus the patch).
- A rock slam run alone, in another process, matches the same place in the full run.
- The first version also reported a tier 3 slam as differing from the tier 2 file.
- `ci-local --jobs data` 46 of 46 with the patch's first version; the guard accepts the row with `--capture` and refuses `--check` in a window.

## Not run

- **The pictures.** The capture half compiles and has never been executed: expect a fix or two on its first run. Start narrow: `--only=rock --blows=slam`.
- A second PC.
