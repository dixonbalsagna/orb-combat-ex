# Netcode's line for World's heap_records (Netcode, 2026-12-18)

**What it's for:** World's park `docs/world/pending/heap-records/` adds the trial row `heap_records` (`data/biomes/craters.json` `globe.heapRecords`: a fallen house's rubble is a store record at its planet point). `trial-switches --check` fails until `net/tools/trial.gd` knows it, so this lands in the same push as World's patch.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `grant-netcode.patch` | `bfb7ddb929b4585125b6f204935e3d52219d5177` | `net/tools/trial.gd`, `docs/net/trial-setup.md` |
| `grant-netcode-after-np-trial.patch` | `c75367fd71c18249ac39a0c9f9a883c79c3d8a3a` | the same change, cut for after Tools' `docs/tools/pending/np-trial-rows/grant-netcode-trial.patch` |

Applies on main 23e7dee61 (World's patch's base, 8c12fde3a, plus a Rendering commit), 0 CRLF.

**Recut 2026-12-20: use the second cut if Tools' np-trial-rows grant lands first.** Both change `NetTrial.line()`, and each falls in the other's context, so the first cut no longer applies after Tools'. The second is the same two-line change with Tools' line as context. On main 13aac01e8 it applies after Tools' grant, with or without Tools' waves grant (in either order), and `heap-count`, `walls-trial` and `wall-contact` still apply after it. Apply checks only: the change itself is unchanged, so it wasn't run again. 0 CRLF.

## What it does

- **A match arm, beside `crater_cut_only`.** The sim reads the switch in every match on the globe: `"heap_records": heapRecords(_held(id, on, WorldCraters.globeHeapRecords()))`.
- **`NetTrial.heapRecords(on)` works the same way as `craterCutOnly`.** It sets the parsed file's `globe.heapRecords` and `WorldCraters.setHeapRecords`. There's no hash to remake, because `WorldContact.dataHash` is built on every call and names the switch while it's on.
- **Unlike the cut, it writes.** A house that falls with it on lays a record in the store, which is hashed and kept by snapshots like any other. So a match has to start with the switch as it will play, which `apply` does before the match.
- **The trial line** says `heaps as records true`.
- **`docs/net/trial-setup.md`** has a bullet for it.

## Checked (scratch copies of main 23e7dee61 + World's patch + this one)

- **`trial-switches --check`:** fails with World's patch alone ("1 problem"); with this line, "39 row(s) fit this tree and Netcode's trial setup knows each". Self-test: 17 ok.
- **Orb's state** (`orb-state.mjs`: 45 keys of 42 rows, 0 wrong; `cutOnly` and `heapRecords` true):
  - `rollback_check --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120`: PASS, 120 hash comparisons; objects 1747 to 1763, so the landmarks leak fix holds.
  - its negative control: PASS (4 caught).
  - `desync_check --setup=trial --seeds=auto --ticks=720` on lan, its control, and on p120: PASS (5 runs, 11 checkpoints each; the control caught 2).
- **Main's data**, where only `apply` turns it on: `rollback --setup=trial` PASS, and the line says `craters only cut true, heaps as records true`.
- Records: `docs/net/runs/23e7dee6/heap-records-grant/`.

## Not shown
- Whether a house fell in the bots' trial matches, so that a heap record was laid and crossed a rollback. Nothing counts it. World's `heap_records_check` has a peer row. If the EP wants it proved over the network, a `NetTrial.tally` count of `KIND_HEAP` records is a small follow-up.
- `enet_check` (CI only).
