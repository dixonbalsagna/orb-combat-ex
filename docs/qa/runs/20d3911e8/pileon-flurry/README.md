# Pile-On re-read with the flurry rule counting between presses (QA, 2026-12-12)

- **Commit read:** `20d3911e8` (Encounter: the flurry rule counts between the two presses). The tree is a `git archive` of the commit, in Orb's full build state: `node tools/orb-state.mjs` (23 rows, 26 keys, 0 wrong, read back), `--lan` in every cell. `gapTicks` medium 125 comes from the commit's own data. `switches-orb.txt` is the read-back.
- **Control:** the same read on `164972240` (one commit earlier, the rule on landings), same state and seeds: `tables-before-164972240.md`. (I archived that commit first by mistake, because HEAD moved while I worked; it makes the control.)
- **Cells (Medium, seeds 1001 up, the collector's default):** mixed alone 10; mixed two, light-only alone, mash alone, mash two, heavy alone 6 each.
- **Run:** `bash docs/qa/pending/pileon-read/run5.sh <empty work folder> 20d3911e8 setup`, then `cells`; `node sum5.js <out> <before out>`. 2 jobs, below normal, one data folder a cell, all dropped after. 0 script errors.
- `tables.md` holds the new tables with the earlier and control rows beside them.
