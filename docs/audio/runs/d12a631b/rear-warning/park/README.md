# Parked: the warning for a blow from behind, at its new rate

Audio, 2026-12-15. Rulings of 13 December, section 5, step 3. It sounds **only while Encounter's `play.rear` is on** (5d9e362a6, off on main). With the switch off, the old sound plays exactly as before.

## Files

| File | What it is |
| :--- | :--- |
| `rear-warning.patch` | `audio/audio_horde.gd`, `audio/data/horde_cues.json`, `audio/tools/horde_sound_check.gd`, `docs/audio/horde-sounds.md` |
| `grant-tools.patch` | **Tools'**: the schema takes the new `rear` block; three bad-data cases. **Land both in one commit** |
| `wav/1-rear-warning-before-knocks-layers.wav` | The same busy fight three times: today's warning, the two knocks, the old sound with both layers |
| `wav/2-player-one-then-player-two.wav` | With two players: player one's knocks, then player two's |
| `records/` | The recorder, the analysis script and the levels |

Both patches apply on 13e486e42, alone and after `fell-vs-chunky`. The clips have the placeholder music (made by code written with AI).

## What it does

- **Heard every time.** One warning for each warned swing, on its own bus (`Alert`). Effects, voices, music and wind dip 9 dB for a third of a second, and are back before the blow.
- **Whose it is.** With two players the second's is about five semitones higher (ratio 1.335) and the dip is 6 dB. Each player has their own voice, so one warning never cuts the other's.
- **Where.** The attacker's side, the pan held at 60%, at full level however far the camera is.
- **Caption.** Unchanged (`horde.behind`). It doesn't say which player: that is UI's line if wanted.

## Orb's open pick is kept

`rear.pick` in `horde_cues.json`: `knocks` (the default, Game Design's leaning) or `layers` (today's two layers, both sounding, louder, with the same dip). Changing it is that one word. The pick in `pending/cap-layers` about the old-rate warning is separate: with `play.rear` off nothing here changes, lost layer included.

## Measured (Orb's state, a busy fight with music)

| | Peak, dBFS | At least 10 dB over the fight in some band |
| :--- | ---: | ---: |
| Today's warning | -15.8 | 0 ms |
| Two knocks | -6.2 | 140 ms |
| Two knocks, player two | -6.2 | 110 ms |
| Both old layers, louder | -7.5 | 40 ms |

A light hit peaks at -9.4. The limiter holds nothing. Nobody has listened, me included.

## Checks

| Run | Result |
| :--- | :--- |
| `horde_sound_check`, `tone_check`, `warm_check`, `warm_async_check`, `sets_check`, `host_check`, main's data | 0 failed each, 0 script errors |
| `horde_sound_check`, Orb's state with the `rear_third` row (29 keys of 26 rows) | 7 fail, all the known thud, half and knock rows that `fell-vs-chunky` fixes; every new row passes |
| `warm_check`, Orb's state | 0 failed |
| `tools/validate.js` and its self-test | 0 errors; 10,597 of 10,597 |

Real matches in the check, two minutes each with standing players: every warned swing had one warning (main: 10 alone, 26 with two; Orb's state: 8 and 19).

## Not proven

- By ear, nothing.
- Heard in a browser: the dip goes through the page's bus levels, not tried there.
- `pile-on` with a second player joining half-way: the pitch follows who is in play at the moment of the warning, by code, not tested by a join.
