# flight-start-row: the hold's flight-start row stages its own start (Audio and Music, 2026-12-12)

Brief: the EP. `horde_sound_check`'s row "every flight start is heard once" wanted at least one flight start in six real matches and got 0 in Orb's build state: the pack closes in, so every body the hold took was already inside the lunge's reach (`sim/director/horde.gd`, the hold). The staged sound rows passed. Built on main 193f6d161; applies to 06133ff1b.

## The change (`audio/tools/horde_sound_check.gd`, +19, one file)

A flight starts only from beyond the lunge's reach with nobody within `target.tradeBh`. In the six-seed section the tick before each press (every 200 ticks) the bodies in the fight are now put 4 bh past both distances on the player's facing side, a body's width apart (`_clear_the_way`, which says why). So a flight really starts, in any build state. What the row checks is unchanged: every start heard once, no second with more than 2 whooshes.

## Proof (records/)

| Run (one Godot at a time, below normal) | Flight starts | Heard | Result |
| :--- | ---: | ---: | :--- |
| Orb's full state, the old row | 0 | 0 | the row fails (and 7 more, below) |
| **Orb's full state, restaged** | **54** | **54** | the row passes |
| **Main's data, restaged** | **56** | **56** | **0 failed, 0 SCRIPT ERROR** |
| Main's data, restaged, with its fault put back (the hold's `go` made silent) | 56 | 0 | the row fails: "heard once (0 for 56)"; the staged whoosh row and the take and kept rows fail too |

Orb's full state is main 193f6d161 with `docs/sim/runs/eb0eca552/rows-own-switch/scripts/flip_trial.mjs` (the 20 trial rows) and `flip_lan.mjs` (the three `--lan` rows) run on a scratch copy.

## Anything else that differs in Orb's state: yes, 7 more rows fail there (they pass on main's data)

The cause is one change: Orb's state turns on `chunk_cues` (the brawl trial switch), so the plain light is the chunky one (peak -7.4 dB, heard centroid 555 Hz, 81 ms), where on main it is the thin one (about 1,020 Hz, 65 ms). Three of my rows compare a sound with the plain light, and were tuned against the thin one:

| Rows | Fails because | In Orb's state |
| :--- | :--- | :--- |
| the target knock: "average over the first 120 ms is also about 10 dB under" (1) | gap of 13.2 dB, the band is 10 plus or minus 3 | the chunky light is louder, so the knock reads 13.2 dB under; its peak row (11.0) still passes |
| the felling light is "clearly the finish": lower and longer and +3 dB (3: fodder, bruiser, speedster) | "lower" only: the finish's centroid is 620, 602 and 612 Hz against the light's 555 | +4.4 to +6.8 dB over the light, 188 to 234 ms against 81 ms: it still reads as a finish by level and length |
| the flurry's half is "smaller, duller and no longer" (3 seeds) | "duller" only: 539 to 542 Hz against 555 | 8.0 dB under the light's peak, 10.6 dB under its first 250 ms, 30 ms against 81 ms |

These are not faults in the game; they are sounds tuned against the thin light and a check that says so. I did not change them: the fix is a sound-design choice (retune `horde.fell` and `horde.half` lower and duller against the chunky light, which is what Orb's build plays, and widen the knock row's band), and I'd rather you say go. Cheapest honest alternative: compare these rows against whichever plain light the build plays, which they already do, and let them fail until retuned.

Everything else in the check passes in Orb's state, including the roof rows, the fall flight rows and the real-match rows.

## Not changed

No sim file, no data, no schema. The patch has 0 CRLF; content screen 0 hits; no user paths in `records/`.
