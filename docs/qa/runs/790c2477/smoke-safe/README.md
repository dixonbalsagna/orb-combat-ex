# Smoke of the replacement LAN copy (the "-safe" zip, commit 790c2477d), QA, 2026-12-21

Zip `orb-combat-ex-ORB-PRIVATE-windows-x86_64-790c2477-lan-horde-safe.zip`, sha256 `53596d8e…2bde` (matches the .sha256 file). Same commit and same trial rows as the morning copy (docs/qa/runs/790c2477/smoke/), with `heap_records` OFF. Headless, two lanes, below-normal priority, own data folders; four runs, all exit 0, 0 script or parse errors (only the usual dummy-renderer "leaked at exit" lines).

**Verdict: GOOD TO PLAY.**

| Check | Result |
| :--- | :--- |
| Starts to the menu | Pass: boot to the how-to card 21 s; the modes list opens (as this morning) |
| Switch read-back from the program's own pack | Pass: 54 rows, 57 keys, 0 wrong, with the `heap_records` key expected OFF (`craters.json globe.heapRecords` false) and the other 56 as Orb's state, which holds the six Pile-On rows (tough, juggle, knock, charge, beams, energy) and host waves. In play, `WorldCraters.globeHeapRecords()` read false |
| Pile-On alone | Pass: to the 275 s cap, wave 4, 123 felled, no errors |
| Pile-On with two seats | Pass: player two joined at 1.8 s; to the 500 s cap, wave 6, 318 felled, no errors; worst frame in the 10 s after the join 44 ms (headless, not a PC figure) |
| Big planet builds | Pass: planet size Big offered, built in 31 s, then 21 s of play, wave 1; the one long frame is still there (8.3 s in the "ring" phase, as this morning's 5.7 to 7.2 s) |
| Houses that fall leave mounds | Pass: in a Solo match the eight nearest buildings were brought down with the sim's own `WorldStructures.collapse` (this case writes the sim, scratch only). All eight fell, the ground's rubble record went from 0 to 790.3 over 23 columns after 10 s of play, no errors. With heap records off this is the older mound path |
| Clean quit | Pass: Quit from the pause list exits 0 in all four runs |

Not covered: houses felled by real play (they are brought down by the probe); juggle, knock, charge, beams and energy working in a fight (the bot never charges or fires a beam); a real LAN (no network here); frame times on a real PC; whether the two-PC desync is gone (that needs two PCs).
Probe and runner: `scripts/` (the morning's, with the `mound` case added). Logs: `logs/`.
