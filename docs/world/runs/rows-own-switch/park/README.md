# rows-own-switch: five World check rows that read a switch from the data

World & Environment, 2026-12-12. Asked for by the EP: five rows in my two checks fail on Orb's build state though the game is right. Checks only: no sim code and no data change, so the golden can't move.

**Result: with the patch both checks pass on main's data and on Orb's full state** (the 20 rows of `tools/trial-switches.json` plus `--lan`'s three). Each row now sets its own switch.

| Patch | Files (both World's) | sha1 |
|---|---|---|
| [rows-own-switch.patch](rows-own-switch.patch) | `sim/world/tools/roof_send_check.gd`, `sim/world/tools/pack_land_check.gd` | e64c0f8500dbc9023bf87c44e794b902d55fedfb |

Applies with `git -c core.autocrlf=false apply` (checked with `--check` on HEAD 2ecba1396; 0 CRLF). It needs no grant and nothing has to land with it.

## The rows

| Check | Rows | What they assumed | Now |
|---|---|---|---|
| roof_send | `off in the data`, `off: no candidate and no plan`, the hash row | the data says the roof send is off | the check calls `setRoof(false)` first; the first row is renamed to say what it tests |
| pack_land | `off in the data`, the hash row | the data says the pack landing is off | the check calls `setPackLand(false)` first |

**One more thing the roof check needed.** The hash row asks whether the roof's file adds itself to the data hash, as a prefix extension. The pack landing's file comes after the roof's in the hash, so with the pack landing on (Orb's state) the "off" hash is no prefix of the "on" one. My first fix passed two of the three rows and left this one failing on Orb's state. The row now also puts the pack landing off for its length and puts the data's value back after it, so the rest of the check runs in the state it was given.

## Proof

All runs are in [gates.txt](../../runs/rows-own-switch/gates.txt): one Godot job at a time, below-normal priority.

| Run | Main's data | Orb's full state |
|---|---|---|
| roof_send, old rows | passes (CI) | 3 failed (the three named rows) |
| pack_land, old rows | passes (CI) | 2 failed (the two named rows) |
| roof_send, with the patch | 0 failed | 0 failed |
| pack_land, with the patch | 0 failed | 0 failed |
| both negative controls | 11 and 4 rows fail | the same rows fail |

Breaks made on purpose, to show that the changed rows still fail (Orb's state, patched checks):

| Break | Rows that fail |
|---|---|
| `setRoof(false)` cannot turn the roof off | the three roof rows |
| `roofCandidates` without its switch guard | `off: no candidate and no plan` only |
| `dataHash` without roof.json | the roof hash row only |
| `setPackLand(false)` cannot turn it off | both pack rows, and two landing rows that depend on it |
| `dataHash` without packland.json | the pack hash row only |

## Left alone

The first row's old name said "in the data": it now tests that `setRoof(false)` and `setPackLand(false)` do what they say. Nothing asks the data's own value any more. The data's switches are read by the game and by Tools' switch gates, not by these checks.
