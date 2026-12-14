# planner-rows: the review of planner-cost's field.gd, and memo_check's repair

Simulation & Engine, 2026-12-13. The EP's brief: review Encounter's [grant-simulation.patch](../../../director/pending/planner-cost/) (`sim/core/field.gd`), and repair `memo_check` in Orb's full state.

**Answer: yes, with rows.** The grant is right as it is. The rows keep it right when somebody changes it later, with one line added to `hold`.

| Patch | Files (all Simulation's) | sha1 |
|---|---|---|
| [memo-mode.patch](memo-mode.patch) | `sim/core/tools/memo_check.gd` | 440ca25045dd5173fdc1acf78df695606bd33ee0 |
| [planner-rows.patch](planner-rows.patch) | `sim/core/field.gd` (one line), `sim/core/tools/memo_check.gd`, `sim/core/tools/ceil_check.gd`, `docs/architecture/field-ground.md` | c0a66940552a125400b8a0b4b6053b12a8cc9b07 |

Apply in this order, with `git -c core.autocrlf=false -c core.eol=lf apply`:

1. `memo-mode.patch`. It stands alone on today's main and can land without the rest.
2. Encounter's three planner-cost patches.
3. `planner-rows.patch`. It tests functions the grant adds, so it lands in the same commit as those three.

Checked on `4f61c3eb5`: all five apply. The runs are on `3c59a062e`. The golden can't move: `parity.gd` is clean with all five in.

## The four questions

| Question | Answer |
|---|---|
| **The last biome point, across a rollback** | Safe. It's good only for the exact same point and while nothing has moved: a rollback's state is compared number by number at the next read, and any difference forgets it |
| **A swap between two fights** | Safe. Both fights stand on one line and one store, and those are what the point hangs on |
| **Two online players on different frames** | Safe. What's kept is what a fresh read gives, so a player who has it and a player who doesn't get the same answer |
| **Can the read counter reach a hash?** | No. It's not in the match's state, and the hash and the rollback copy only walk that state. Nothing in the game reads it but the planner's test log. Runs with the counter set to wild numbers hash the same |

## How I know

**I played matches tangled together.** My probe plays a match alone and keeps its digest for every tick. Then it plays two matches turn by turn in one process. Each is rolled back every third tick over 3 to 8 ticks (with wrong presses, where a pad plays), with biome reads between ticks and the counter moved. Anything kept from the other match or from a wrong guess would show.

- **8 matches, 300 rollbacks each, no tick different,** on main's data and in Orb's full state: one-on-one, Pile-On with one and two seats, two fights, and two matches on the same line with different presses.
- **The same digest on every tick as main without planner-cost,** for 4 of those matches on each state.

**The digests alone aren't enough: they don't notice a stale biome point.** I broke the point's key on purpose and they stayed the same, because a fight rarely asks for the exact point another match asked last. So a second copy of the game checks itself at every read:

| Read by read | Main's data | Orb's full state |
|---|---:|---:|
| Reads made while a plan holds | 109,972 | 147,248 |
| ... of them not that state's | 0 | 0 |
| Plans that changed the line, the records or the store | 0 of 218 | 0 of 286 |
| Biome points given from the kept one | 153,070 | 153,718 |
| ... of them wrong | 0 | 0 |

With the key broken, that copy counts 5,080 wrong ones.

**On a turning line,** where the planner swaps the line for the one the swing ends on: 280 plans, each the same with the savings as with every read whole, and the old line is back afterwards.

## The one line

`hold` now lets go first. If a plan ever stops halfway on a script error, its hold stays open until the next tick, and a second plan before then would read the first one's ground. Nothing does that today. It costs nothing.

## The rows

**`memo_check`** (76 s here, was 61):

- **The last biome point,** asked again at 48 places: on a turned line, after a rollback, beside another planet's match and past a crater. The right answer changes 180 times on the way, so a stale one shows.
- **A hold** reads its own state, every read is counted, and the next plan, the next tick and `letGo` each end it.

**`ceil_check`** (46 s here, was 31):

- **The bound on a short stretch,** which the planner now trusts to skip its reads: 24 walks round planets 7, 12 and 2, on clean ground and over craters, heaps and pools, on turned lines. Planet 2's lines cross lakes. Nothing a flight reads is over it. No check asked this of `groundCeilAt` before, at either length.

**Eleven faults put in `field.gd`, all noticed:**

| Fault | Noticed by |
|---|---|
| The biome point forgets to check that anything moved | `memo_check`: 90 wrong |
| ... or never looks at the state at all | 222 wrong. My first draft missed this one: it read the ground itself just before asking |
| The fine biome answers with the coarse one | 110 wrong |
| A hold doesn't bind its state first | 1 row |
| The tick doesn't close a hold | 1 row |
| `letGo` does nothing | 2 rows, 14,208 stale numbers |
| A hold doesn't let go first (the one line) | 1 row |
| The bound forgets the stretch's far end | `ceil_check`: 24 rows |
| ... forgets lakes | 6 rows, all planet 2's |
| ... forgets heaps and pools | 12 rows |
| ... reads the next stretch | 48 rows |

## memo_check in Orb's full state

**Stale, not a fault, and mine.** It named no mode, so with the trial's switch on it played Pile-On, where two computers dig nothing. Its two red rows say exactly that: the fight wrote no records. It names one-on-one now. Both fights dig (21 and 15 records) and it's clean on both states, with its control.

## What I didn't look at

Encounter's and World's own patches, beyond running them. `planner_reads_check` and `launch_cost_check` pass with everything in.

The runs: [docs/sim/runs/3c59a062e/planner-cost-review](../../runs/3c59a062e/planner-cost-review/gates.txt).
