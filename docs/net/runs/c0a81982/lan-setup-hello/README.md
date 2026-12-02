# lan-setup-hello runs (Netcode, 2026-12-02)

**Tree.** A scratch copy of main c0a81982 with `lan-setup-hello.patch`, which is the same code as the parked one, line endings aside.
- lan_check.txt ran the parked code.
- lan_check-negative.txt and transport_check.txt ran it one edit earlier: the offer row's end check, a main-path row the control doesn't run.
- transport_check-negative.txt and desync_check-default.txt ran it before Legal's words and the offer row's switch to Medium, which neither reads.

Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once. No SCRIPT ERROR lines.

| File | Command (after `--script res://net/tools/...`) | Result |
|---|---|---|
| lan_check.txt | `lan_check.gd` | **LAN: 0 check(s) failed.** The offer rows:<br>• the joiner, which started on seed 77 and the default touch-down, adopted the host's seed 4242 and touch-down 1, with 3,394 buildings on both;<br>• 19 checkpoints matched, and the full SimHash agreed at all 19 that both PCs hold;<br>• 10 hostile offers were refused before anything was built.<br>535 s |
| lan_check-negative.txt | `lan_check.gd -- --negative-control` | **LAN: 0 check(s) failed**, with the new control: a joiner that answers the offer but keeps its own match is refused on both PCs, and neither session starts. 305 s |
| transport_check.txt, transport_check-negative.txt | `transport_check.gd`, and with `--negative-control` | PASS; 4 of 4 caught |
| desync_check-default.txt | `desync_check.gd -- --seeds=1 --ticks=600 --profiles=lan,p120` | PASS: 18 runs, 0 failures |
| cold-warm-probe.txt | The output of scratch probes (not kept). Each builds one match twice in a fresh process, first build and then a later one, and compares the field records and the world | See below |

## The first build in a process (World's)

The first offer row used planet size Small and failed: the host's world and the joiner's differed in "the ground". The probes found why.
- **Small planet 7 (seeds 77, 999, 4242):** the first match built in a process lays lake record 18 (`S.fieldRecs[18]`, a lake) with other `nodes` and `dug` than every later build in that process.
- **The same match:** base heights, water, the towns and `SimHash` at tick 0 all agree. Only the record differs, so the world check's ground part sees it.
- **Medium (seeds 1 and 4242, the default size, and NetLan's own setup):** first and later builds agree, record for record.
- **Can a LAN match turn?** NetLan's setup has no calm-moment turn (`S.epoch` null).

**Why it matters:** `WorldWaterRec.lakeDepth`, `dugGround` and `shoreFill` read a lake's `nodes` and `dug`. A ring laid during a match (a turn) reads them, so two PCs with different histories could part later, and the world check rightly refuses them now. In the offer flow, the joiner has always built a match before it adopts, and the host may not have, so on Small they are refused.

The offer rows here use Medium (seed 4242, touch-down 1) until World makes lake records independent of what a process built before.
