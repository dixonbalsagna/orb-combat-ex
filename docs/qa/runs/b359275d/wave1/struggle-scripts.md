# Struggle scripts against Hard, before struggle-balance (main b359275d; 24 matches a script, 168 matches; QA 2026-11-30)

Scripts: `qa/godot/wave_read.gd --script=` (slot 0 on the real input hub). `hold` runs on a copy with the computer's surges off (`interrupts.json` `beamPlays.space.struggle.aiHit.hard` 0).
**Scripted player (slot 0) against Hard, struggles only** (rows B, C, E, F of docs/design/wave1-balance-read.md; presses are the sim's own surge cues: sharp / plain / stray a struggle)

| Script, switches | matches | struggles | presses | script wins, all (draws apart) | wins, starting behind by up to 0.10 | wins, starting behind at all | draws | equal beams (same stage and tier) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| hold, on, computer never surges | 24 | 851 | 0.0 / 0.0 / 0.0 | 38.1% (35-41) n=851 | 0.2% (0-1) n=482 | 0.2% (0-1) n=517 | 0 | script 261, computer 73, drawn 0 |
| human, on | 24 | 859 | 3.3 / 0.9 / 0.0 | 19.3% (17-22) n=825 | 19.9% (16-25) n=286 | 15.1% (13-18) n=784 | 34 | script 3, computer 18, drawn 1 |
| still, switches off | 24 | 660 | 0.0 / 0.0 / 0.0 | 0.0% (0-1) n=660 | 0.0% (0-11) n=30 | 0.0% (0-10) n=34 | 0 | - |
| still, on | 24 | 477 | 0.0 / 0.0 / 0.0 | 0.0% (0-1) n=477 | 0.0% (0-3) n=143 | 0.0% (0-1) n=464 | 0 | script 0, computer 49, drawn 0 |
| surge, switches off | 24 | 923 | 8.4 / 0.0 / 0.0 | 99.9% (99-100) n=923 | 100.0% (89-100) n=32 | 97.5% (87-100) n=40 | 0 | - |
| surge, on | 24 | 874 | 6.0 / 0.0 / 0.0 | 82.2% (79-85) n=762 | 96.5% (94-98) n=310 | 81.1% (78-84) n=720 | 112 | script 15, computer 4, drawn 7 |
| surgehold, on | 24 | 848 | 5.9 / 0.0 / 0.0 | 83.0% (80-86) n=731 | 97.8% (95-99) n=267 | 82.2% (79-85) n=695 | 117 | script 17, computer 2, drawn 9 |
