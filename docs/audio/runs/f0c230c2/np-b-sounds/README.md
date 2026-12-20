# The juggle's sounds (Encounter's slice B; Game Design's rulings of 20 December)

Behind `data/fight/horde.json` `juggle.enabled`: off, the sim sends none of these cues and nothing changes.

**Apply together:** `np-b-sounds.patch` (audio, docs) and `grant-tools-horde-cues-schema.patch` (Tools' file: the `juggle` block in `tools/schemas/audio-horde-cues.schema.json`). Without the grant the data job fails.

| Moment | Sound |
| :--- | :--- |
| A body breaks open | a new short low crunch, lower for a bruiser |
| Each follow-up blow | the fight's own hit, half a semitone and 0.5 dB up each time, to the sixth |
| Bounce, landing, rebound off a wall or slope | the felled thud, sized by which |
| A slam | a new deep hit; the crater's crash starts 6 ticks after it |
| The send, the drive down, the body put down | silent, with the reason in the data |

**Found by recording it:** started together, the crater's crash was 15 dB over the slam's hit and buried it. Turning the crash down made the moment weaker than it is today, so it keeps its level and starts 0.1 s later.

**Checked** (copy of 0d10e920d with both patches)

- Every audio check in CI, 20 of them, 0 FAIL on main's data. After the last retune of the slam's recipe and timing: horde_sound, tone and warm again, 0 FAIL.
- Data validation 0 errors; validator self-test 10721 of 10721.
- Four real matches with the juggle on: 144 of 144 breaks, 76 of 76 slams, 126 of 126 landing thuds and 727 of 727 follow-up blows each made exactly one sound.
- Re-run on f0c230c2f (after slice C part 1 landed), both patches applied: horde_sound and brawl 0 FAIL, the same four-match counts, data 0 errors.
- Orb's state: 7 FAIL, the known thud rows (`../fell-vs-chunky/`); the juggle rows pass (859 of 859 follow-ups). `fell-vs-chunky.patch` applies on top.

**Clip** `wav/juggle-into-slam.wav`: a real Pile-On match, recorded off the game's players after the limiter, 3.3 s. Before (hits and crater only), 1.2 s of silence, then after. In the second half: the crunch at each break, the climbing hits, the thud then the crash. Placeholder synthesis, made by code written with AI. Nobody has listened to it.

**For Orb to judge:** does the climbing pitch read as a combo or as a toy (if a toy, `semitones` 0 leaves the loudness climb), and is the slam's thud enough before the crash.

**Not in this patch:** the beam through a crowd (slice C, not landed). The bounce and landing levels do not follow `fell-vs-chunky`'s +2 dB on the dropped thud; revisit them when Orb picks.
