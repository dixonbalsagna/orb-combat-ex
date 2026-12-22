# The heap's radius on the fall cue (`rubbleR`)

For VFX's skyscraper plan: thrown pieces take their slots on the heap from the `building_fall` cue alone. See docs/world/heaps-as-records.md, last section.

Two patches that **land in one commit** (World's line passes the new argument, so it does not parse without Simulation's):

| Patch | Owner | What |
| :-- | :-- | :-- |
| `grant-simulation-rubbler.patch` | **Simulation (grant)** | `FxEvent.rubbleR` (`sim/core/state.gd`), a defaulted last argument of `SimFx.buildingFall` (`sim/core/fx.gd`). Three lines. |
| `heap-cue-radius.patch` | World | `structures.gd` passes the record's radius (0 when no record was laid), two rows in `heap_records_check`, the doc line. |

Not hashed (`hash.gd`'s `FX_FIELDS` is not touched); the other callers of `buildingFall` (the director, the fold, struggle_meet) keep the default 0.

**Checked** (scratch copy of main 8f7bffde2; `git apply --check` again on d81369b8c):
- `heap_records_check`: 0 failed, with the two new rows (switch off: 0 on each cue; on: equal to the record's radius). Negative control: the new row fails.
- **Parity golden: not finished.** 87 rows ok, 0 failed, then the run hit its 1,500 s limit on a loaded PC (exit 124). It needs one more run in a turn the EP gives.
