# World shards re-balanced on measured times (Tools, 2026-12-17)

Parked, frozen once reported. Made on 007439a92. `world-shards.patch`: `tools/world-checks.json` (the `seconds` of all 118 checks, `shardExtra`, the note), and the time note of the world job in `ci.yml` and `tools/ci-budgets.json`. No check added, dropped or changed; `tools/world-checks.mjs` itself is untouched, so the split is still its longest-first greedy.

**Where the times come from.** Each check's time is the log's own group time (`##[group]name` to `##[endgroup]`) in the 21 world jobs of runs 49974360817, 49990815470 and 50006471084, the median of the three, whole seconds. The earlier numbers were the median of five older runs (49005532793 to 49039741222). Shard 2's two extra steps (floorlift, plane) took 69+14, 65+14 and 66+14 s: `shardExtra` 60 becomes 80.

**What it changes.** The shards by the file's own sums (seconds of checks, plus shard 2's extra):

| Shard | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| old split, new times | 585 | 1044 | 794 | 636 | 614 | 625 | 737 |
| new split | 720 | 720 | 720 | 719 | 718 | 719 | 719 |
| those runs, minutes (3 runs) | 9.1 to 15.2 | 16.8 to 19.5 | 12.6 to 18.9 | 10.9 to 12.1 | 10.1 to 11.9 | 9.0 to 12.2 | 10.8 to 13.4 |

The sums agree with the runs (shard 2: 1044 s is 17.4 minutes, the runs took 16.8 to 19.5; each job adds about a minute of set-up). On the new split every shard should take about 13 minutes, against 19.5 at the most before, with the job's budget at 20 and the limit at 35. Shard 1 and 3's slow runs (15.2 and 18.9) were slow runners: the three runs' medians are used, not their worst.

**Checked.** `world-checks.mjs --verify` (118 run, 35 left out), `world-checks-selftest` (21), `ci-budgets-check`, `check-workflows`, `check-scripts-table --check`, `validate.js` pass. The shards together hold all 118 checks once (16 or 17 each). 0 CR bytes; `git apply --check` passes on the shared tree. Not run: CI.

**Risks.**
- 102 of the 118 checks change shard. A check that leans on what an earlier check of its old shard left in the runner's folders (a cached planet, the import's files) would change time; none is known to, and the list's history says each earlier re-split held. The first run on the new split measures it; if a shard runs over about 15 minutes, its per-check times name the cause.
- Some checks moved a lot against the old list (overlap_check 380 s then, 245 now; relax_check 184 then, 253 now), so the old times were stale; a check that drifts again moves its shard by a few minutes at most.

    git -c core.autocrlf=false apply docs/tools/pending/world-shard-rebalance/world-shards.patch
