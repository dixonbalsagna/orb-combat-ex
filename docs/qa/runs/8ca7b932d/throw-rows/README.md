# The trench rows against "all the way to the body" (22 December 2026)

Tree: branch `proof/throw` at `8ca7b932d` with World's park `docs/world/pending/trench-to-the-body` (patch sha1 `dda3eb1d`). Script: `qa/godot/throw_rows.gd`, headless. Staged throws are on planet 4 (planet 7 has no ten open stretches) and are armed as a throw is, so they carry the throw's mark. TH-4 is computer matches on planet 7. Orb's trial switches were not applied; the script turns the trench on itself.

| Row | Verdict | Figures |
| --- | --- | --- |
| TH-6, the deeper end changes nothing | **Pass** | 0 of 40 throws differ from `thrown` off, every tick, within 0.5 units. All 40 marked; the switch cut more in 28. Note, no pass line: with `stayDown` off, 3 of 40 differ from nothing dug |
| TH-7, after it stops | **Fail, 12 of 13** | All 13 have a trench 3 bh behind, level ground under them and nothing dug ahead. The one miss (x 25280) rests 0.15 bh above the ground; it does the same with `thrown` off |
| TH-4, a trench in a fought match | **Fail, 27 of 30** | Computer matches, not throws, so the park does not touch them. All three misses ended in a tumble |
| TH-5, its size | No verdict | The staged bodies land with about 57% of the table's force (3.5 for 6.3, 27 for 47) on mud, snow and shingle |
| TH-19, the heap | No verdict | Only 1 of the landings is on rock or soil. Where there is a heap it reads 0.40, 0.56 to 0.57, 0.80 and 1.12 bh against 0.4, 0.6, 0.8 and 1.1 |

## Found on the way

**A thrown body that comes down from a hop leaves no mark with `thrown` on.** At three of the sixteen spots (x 22720, 31680, 32960; tier 3) the body leaves a crest, comes down 16 to 18 bh on and lies still. With `thrown` on the store gets no groove at all; with it off, a furrow 0.26 bh deep. Those three are set aside from TH-7.

## What TH-7 judges now

60 ticks after the stop: within 1 unit of the ground and not launched, no more than 0.1 bh dug under the body, none of 24 places up to 6 bh ahead dug more than that. A run with no trench 3 bh behind gives no verdict.
