# horde-probe-band: reading 11 on target 1's band

Simulation, 2026-12-11. This goes with Encounter's horde-tougher cut 2 (`docs/director/pending/horde-tougher/`). It applies on HEAD 863fe91c8.

**Owner.** `sim/director/tools/horde_probe.gd` sits under `sim/director/`, which is Encounter's path. Simulation ported the probe on 2026-12-06, but it landed in Encounter's commit 6541773fa. So this patch is for Encounter's file and needs Encounter's yes; Game Design owns the number.

**What changes** (`horde-probe-band.patch`, sha1 fb633cdcff8b2ca26df763e6ad240396f9c9af10, 3 lines):

| Reading | Was | Now | Why |
| :--- | :--- | :--- | :--- |
| 11, alone | 4 to 8 s (Game Design 2026-11-15) | **8 to 16 s**, with the same rule: the median and 9 of 10 seeds inside | `docs/design/pile-on-tuning.md` target 1: "Twelve fodder in 8 to 16 s alone (was 4 to 8 s at toughness 1)" |
| 11, two players | a band, 3 to 6 s | **INFO line: the spread and median are printed, with no pass or fail** | The page has no two-player band. Target 1 bands one player only, and target 5 reads two players by body lost, reach and run length. If Game Design wants a band for two, the line goes back to `_say(_band11(...))` with their numbers |

Cut 2 read 12.4 s alone (11.1 to 13.7, Encounter's four seeds). That's inside the new band.

**Who reads it.** Nobody automatically. The probe calls itself "a reading, not a gate". No CI job, gate or tool runs `horde_probe.gd`. Only hand reads run it, Game Design's and Encounter's. So until this lands, only a hand read flags cut 2, with the old band.

**Checked.** The patched file parses (`--check-only`, on a scratch copy of HEAD with cut 2 applied). The patch has no CRLF and applies on HEAD.
