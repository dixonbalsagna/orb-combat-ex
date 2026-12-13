# world-shards: the budgets check sees matrix jobs, and the world shards are balanced by time (2026-12-12)

Patch `world-shards.patch` (sha1 `780bf5d45889dc2e4d1ade47739670941bab5cb5`), cut on `f9cf66059`. CI and Tools files only; no game file.

```
git apply docs/tools/pending/world-shards/world-shards.patch
```

## The budgets check

`ci-budgets-check.mjs --runs` matched a job by its exact name. A matrix job's name in `ci.yml` holds `${{ ... }}`, so the world shards and flash cases never matched and were passed over in silence. It now matches them, and says by name any job it cannot match. Two self-test rows fail with the old matching.

## The shards

`tools/world-checks.json` gains `seconds` (each of the 117 checks, the median of five runs' logs) and `shardExtra` (shard 2's two other steps). `--shard K/5` gives the longest check first to the lightest shard. Still five: a check with no time counts as the middle one, so World adds checks as before.

Longest shard in minutes, computed from each of the five runs' own check times (shard 2's extra minute included; add about 0.6 of set-up):

| Run | Checks in all | Dealt round (as it was) | Balanced |
| :--- | ---: | ---: | ---: |
| 49039741222 | 96 | 25.1 | 19.9 |
| 49012049712 | 95 | 25.2 | 20.0 |
| 49005532793 | 90 | 25.5 | 18.5 |
| 49020680009 | 81 | 21.7 | 17.9 |
| 49033167537 | 81 | 23.0 | 17.7 |

**Five fit in 20 minutes on a usual runner (about 19), and are a little over on the slowest seen (20.5 with set-up).** Six would be about 3 minutes less each. Going to six is the matrix line, `/5` to `/6`, the `=== 5` in world-checks.mjs that applies `shardExtra`, and the self-test's real-list row.

## Other jobs over budget

The fixed check on the latest successful run (49039741222): **only the world shards** (26 and 24). On the two runs before it, from before the rebalance, also `godot-sim-b` (36) and `godot-roll-render-c` (33), both since moved. Nothing else was moved here.

## Checks

world-checks self-test 21 of 21, ci-budgets self-test 9, `--verify` (117 checks), workflow lint, paths and shell, scripts table and content screen pass. Node only; the new split has not run on a runner.
