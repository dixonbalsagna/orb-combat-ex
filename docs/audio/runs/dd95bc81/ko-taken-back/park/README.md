# RUN AND PASSING: the music follows "the match is over" both ways

Audio, 2026-12-13. **Run on main's data and in Orb's build state** (results under "Runs"). Two patches, **land them in one commit** (the music data's schema is closed):

- `ko-taken-back.patch` (sha1 `9c929d1513b2`), Audio's files.
- `grant-tools.patch` (sha1 `2ba68b6fdde7`), Tools': one optional boolean, `pile_on_end`, in `tools/schemas/audio-music.schema.json`.

Both `git apply --check` clean on `dd95bc81b`.

## What was wrong

The music ended on the `ko` event (or on `game.ko`) and never looked again. With two PCs a tick is shown before both players' presses are in, and the re-run sends no events.

| Case | Today | With the patch |
| :--- | :--- | :--- |
| A K.O. is shown, then a late press takes it back | Music stays ended while the match goes on | The end sting stops, the fight loop comes back up |
| 2v2 with hits across: one man out, his partner standing | Music ends | Carries on |
| 2v2 with hits across: the last man falls in the other fight | Music never ends | Ends |
| Pile-On: the run ends | Music never ends | The same as today, unless `pile_on_end` is on; then it ends |
| A one-on-one K.O. that only the re-run had | Ends already (it read `game.ko`) | Ends |

`AudioScore` now reads `SimCore.ended(S)` every tick and ignores the `ko` event. It reads the sim and never writes it. `AudioMusic` learns one word, `resume`.

**`pile_on_end` (music.json) ships off.** It is the one new sound here: the end sting on top of Pile-On's own run-over sound, which Orb has not heard together. Everything else is a correction and needs no switch.

**Orb's clips (`wav/pile-on-lost.wav`, `wav/pile-on-won.wav`):** the run ending as today, 1.2 s of silence, then with the sting. Recorded off the game's own players in Orb's state, unscaled. The music in them is our placeholder, made by code written with AI.

## Rows (`audio/tools/score_check.gd`)

- New section 3b, eight rows, and two rows on the real player in section 4.
- Run against today's code, 8 rows fail: the taken-back K.O., both 2v2 rows, the two `pile_on_end`-on rows and both player rows. The `pile_on_end`-off row passes today: it pins that nothing changes.
- **The "only the re-run had it" direction cannot fail by itself today in a one-on-one.** Its one-on-one row fails today only because the row before it left the music ended. Where the direction does fail today is the last 2v2 K.O. in the other fight (and, with `pile_on_end` on, the Pile-On run). Those are its rows.
- The old knock-out row now sets `game.ko` as well as sending the event.

## Runs (scratch copies, one Godot at a time, below normal)

| Data | `score`, `moments`, `sets`, `brawl`, `carry`, `tug` |
| :--- | :--- |
| Main's | all pass, 0 FAIL, 0 script errors |
| Orb's state (the trial and LAN rows) | all pass, 0 FAIL, 0 script errors |
| The new rows against today's code | `score_check` fails 8 |

In Orb's state three rows of `score_check` failed on the first run: they did not name the mode, so they tested a Pile-On run. They say `"horde": false` now.

## The K.O. sound

A patch of its own: [ko-thud](../ko-thud/).

## Own-ending

Nothing needed from me for its K.O.: the `ko` event and `SimCore.ended` cover the thud and the music.
