# The charge reader tells the kinds of spent hold apart

QA, 2026-12-17, for the EP. Reader only (`qa/`, mine): no sim, no data. Game Design's rulings §7, the third kind, and Encounter's finding on the 7 "queued" holds (`docs/director/pending/hold-kinds/README.md`).

## What changes

`charge-reader-kinds.patch` (two files, 35 and 5 lines changed, 0 CR; it applies to `qa/godot/charge_players.gd` and `qa/charge-read.js` as they are at HEAD):

1. **Spent holds are counted by kind**, from the press's own cues and feed: meeting a rival returning from a send (cue `return_met`), answering his taunt (cue `challenge_answered` alone), flying in at a downed rival, a lunge, a queued press with nothing earlier to account for it, other. The returner's meeting plays the taunt answer's cue and feed line, so it is told apart by `return_met` arriving as well.
2. **An exchange is tied to the press that began it.** When a hold's press was queued (cue `press_ack` "queued") and an earlier press of the pad, already let go, is still on its way (90 ticks), the exchange line is that press's. It is counted as "Exchanges of an earlier press", and no longer as a spent hold.

## Check run

Seeds 11 to 13, all six arms, Medium, Orb's state, on `5d9e362a6` (before the two charging parks): `check-run-table.md`.

| | Spent | By kind |
| :--- | ---: | :--- |
| The changed reader | 34 | meeting a returner 24, flying in at a downed rival 8, taunt answer 1, queued with nothing earlier 1 |
| Exchanges of an earlier press, no longer credited | 7 | |

The 24 returners, the 1 true taunt answer and the 7 earlier presses are Encounter's counts. Spent plus earlier is 41. The old reader counted 43 on the same seeds and arms of the older 77bd10806 tree, so the two trees differ by 2.

One queued press still has nothing earlier to account for it (room, B). I haven't traced it.

**Not checked:** the 16 left going to 0 with the parks in. That is read when they land.

## Next

After the parks land: Game Design's §3 gate read (60 an arm, the adopted values), with this reader.
