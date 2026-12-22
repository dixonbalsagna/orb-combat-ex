# Pile-On reads for the new waves, QA, 2026-12-21 (PARTIAL: one player only, waves 1 to 4)

For Game Design (`docs/design/pile-on-waves.md`) and the event count. Main at `8f7bffde2` in Orb's state, Medium, scripted pads (mixed buttons), headless, 5 runs (seeds 1001 to 1005). Script `qa/godot/pile_reads.gd` (my `pileon_read4.gd` players with the new records), tables `qa/cue-count.js`. 0 script errors. Full table: [one-player-table.md](one-player-table.md).

**Held, to run when the PC is free:** two players (wave lengths and the distance between partners at each break), and waves 5 and 6 for one player. My script stopped these runs at the old 12-minute cap, not the six-wave one, so wave 5 is cut off by the script, not by the game.

## Wave length, one player (rest between waves not counted)

| Wave | Runs | Median | Shortest to longest |
| ---: | ---: | ---: | :--- |
| 1 | 5 | 1:52 | 1:47 to 1:58 |
| 2 | 5 | 2:25 | 2:23 to 2:35 |
| 3 | 5 | 2:48 | 2:35 to 3:06 |
| 4 | 5 | 3:15 | 3:10 to 3:33 |

Waves 1 to 4 alone are about 10 minutes of fighting. Game Design's check is a six-wave run for **two** in 10 to 15 minutes; this is one player with a scripted pad, so it does not answer that yet.

## Is a house in reach when a wave starts (one player)

The test is the director's own for a roof send (`WorldBrunt.roofCandidates` from where the player is as the wave starts).

| Wave | Starts with a house in reach |
| ---: | :--- |
| 1 | 5 of 5 (about 12 houses: the start town) |
| 2 | **0 of 5** |
| 3 | **1 of 5** |

So as it plays now, waves 2 and 3 mostly open away from any house. Where a wave starts is where the pad had chased the last body, so a person may drift differently.

## Events (one player, per run, 12 minutes)

A body broken 172, juggle sends 707, slams 151, `launch` 80, `building_hit` 1.0 (4 of 5 runs). The whole list is in the table.
