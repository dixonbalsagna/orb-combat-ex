# Struggle scripts against Hard, after the struggle balance (main 23f4848b; 24 matches a script; QA 2026-11-30)

`hold` runs on a copy with the computer's surges off (`interrupts.json` `beamPlays.space.struggle.aiHit.hard` 0).
**Scripted player (slot 0) against Hard, struggles only** (rows B, C, E, F of docs/design/wave1-balance-read.md; presses are the sim's own surge cues: sharp / plain / stray a struggle)

| Script, switches | matches | struggles | presses | script wins, all (draws apart) | wins, starting behind by up to 0.10 | wins, starting behind at all | draws | equal beams (same stage and tier) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| hold, on, computer never surges | 24 | 884 | 0.0 / 0.0 / 0.0 | 0.0% (0-1) n=532 | 0.0% (0-1) n=532 | 0.0% (0-1) n=532 | 352 | script 0, computer 0, drawn 349 |
| human, on | 24 | 826 | 3.5 / 1.0 / 0.0 | 66.9% (63-70) n=721 | 61.9% (57-66) n=433 | 61.9% (57-66) n=433 | 105 | script 19, computer 4, drawn 5 |
| still, switches off | 24 | 660 | 0.0 / 0.0 / 0.0 | 0.0% (0-1) n=660 | 0.0% (0-11) n=30 | 0.0% (0-10) n=34 | 0 | - |
| still, on | 24 | 532 | 0.0 / 0.0 / 0.0 | 0.0% (0-1) n=532 | 0.0% (0-1) n=284 | 0.0% (0-1) n=284 | 0 | script 0, computer 28, drawn 0 |
| surge, switches off | 24 | 922 | 8.4 / 0.0 / 0.0 | 99.9% (99-100) n=922 | 100.0% (89-100) n=31 | 97.4% (87-100) n=39 | 0 | - |
| surge, on | 24 | 875 | 6.0 / 0.0 / 0.0 | 99.2% (98-100) n=776 | 98.6% (97-99) n=442 | 98.6% (97-99) n=442 | 99 | script 28, computer 0, drawn 0 |
| surgehold, on | 24 | 923 | 6.0 / 0.0 / 0.0 | 100.0% (100-100) n=923 | 100.0% (99-100) n=602 | 100.0% (99-100) n=602 | 0 | script 21, computer 0, drawn 0 |

## Row D (two scripted pads, 6 matches of 200 s)

| Struggles | with stages that differ | the bigger beam starts ahead | the bigger beam wins (draws apart) | drawn |
| :--- | :--- | :--- | :--- | :--- |
| 154 | 154 | 100.0% (98-100) n=154 | 53.7% (45-62) n=134 | 20 |
