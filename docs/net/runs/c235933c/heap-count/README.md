# Heap records proved across rollbacks (Netcode, 2026-12-18; the EP's follow-up to heap-records-grant)

**What it's for:** proving that a heap record (World's `globe.heapRecords`) is taken back by a rollback and laid again, over the network checks. Check only; nothing in the game changes.

| Patch | sha1 | Files | Applies |
| :--- | :--- | :--- | :--- |
| `heap-count.patch` | `af6f6e175dc38585ff124457c410eb38c6999fd4` | `net/tools/trial.gd`, `net/tools/rollback_check.gd`, `docs/net/trial-setup.md` | after `docs/net/pending/heap-records-grant/grant-netcode.patch`, on main bdefca363. 0 CRLF |

It needs `WorldStore.KIND_HEAP`, which is already on main. With heaps as records off, nothing changes.

## Why a count alone wasn't enough

The tally came first. On it, the bots felled **no house**: none in the trial's 900 ticks, and none in a Pile-On's 1,300, even with 2 roof sends into houses. So the count read 0, and the check could only say "untested here" (`hco-rb-trial`, `hco-rb-pileon`).

## What it does

- **`NetTrial.heaps(S)`** counts the store's `KIND_HEAP` records. `tally` adds the ones laid, and the summary says "N heap records laid" while the switch is on.
- **`NetTrial.Flights.heaped`** counts the rollbacks that re-ran a tick that laid one: restored with fewer heap records than the last tick began with. `rollback_check` now makes Flights for `--setup=trial` too, not just `pileon`.
- **`rollback_check` fells houses when heaps as records is on** (`_forceFell`). The house nearest the first fighter falls before tick 300 and every 50 ticks after it, to 50 before the end. It happens on every run of those ticks and in the straight run, through `WorldStructures.collapse`, as World's `heap_records_check` fells one.
  - **Several falls, not one.** Whether a rollback re-runs a given tick is chance. One fall at tick 300 alone was crossed by none of 630 rollbacks (`hco2-rb-trial`): the heap is laid in tick 300's step, and those rollbacks ran 299..300 and then 301..303.
  - **The replay check passes the falls.** A felled house is not an input, so the straight run's replay check lets it through, as it does a forced calm turn (`hco3-rb-trial` failed "replay FAILED" until it did).
- **The verdict** (`_trialVerdict`):
  - fails if heap records were laid and the sessions rolled back, but no rollback re-ran a tick that laid one;
  - says "untested here" if no record was laid at all.
- **With it on, CI's main-data trial line plays it too**, once World's park and the grant land: `NetTrial.apply` turns `heap_records` on there.

## Runs (scratch copies of main 23e7dee61 + World's heap park + the grant + this; one Godot at a time, below normal; records in `docs/net/runs/23e7dee6/heap-count/`)

| Run | State | Result |
| :--- | :--- | :--- |
| `rollback_check --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | Orb's | **PASS**: 12 heap records laid; a heap record laid inside 7 and 7 of the p120 rollbacks; 120 hash comparisons; replay verified (`hco4`) |
| the same | main's data (`apply` turns it on) | **PASS**: the same numbers (`hcm-rb-trial`) |
| `--setup=trial ... --profiles=p120,far --negative-control` | Orb's | PASS, 4 caught (`hco3`, with the falls; before the replay exemption, which the control doesn't reach) |
| `rollback_check --setup=pileon --seeds=1 --ticks=1300 --profiles=lan,p120` | Orb's and main's data | **PASS** both: 20 heap records laid; laid inside 14 and 13 rollbacks; 5,200 hash comparisons; the flying body and the eased entrance still crossed (355/356, 113/108) |
| one fall only, at tick 300 | Orb's | FAIL "laid 1 heap record(s) in the straight runs, and none inside any of 630 rollbacks": the anti-vacuity guard firing as meant (`hco2`) |

## Not done
- `desync_check` and `enet_check` don't fell houses; only `rollback_check` does.
- No negative control plants a rollback that keeps a heap record wrongly. The hash comparisons at every confirmed tick cover the store, and they passed with the heaps inside rollbacks.
