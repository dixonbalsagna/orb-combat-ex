# The music system (Audio and Music, 2026-11-28)

Orb: "I want a lot of improvements to our sounds and music to occur during alpha." Direction: tongue-in-cheek, riff-heavy speed metal, from Orb's own Suno takes (`suno-direction.md`). **Nobody has heard any of it.** Off by default: `audio/data/music.json` `enabled`.

## What plays

| When | What |
| :--- | :--- |
| The start menu | The menu loop |
| A match starts | The start sting, then the fight loop |
| The fight gets hot | A second layer on top, in step: a beam struggle or a finisher (full), a fighter on the brink (0.85), the 6 s after a transformation (0.9), a fighter badly hurt (0.65). Up over 0.8 s, down over 4 s |
| Big moments | The music ducks: the knock-out, a finisher, a transformation (and the struggle's own beats already duck it) |
| The match is over (`SimCore.ended`: the last knock-out) | The fight loop fades out and the end sting plays |
| A Pile-On run ends | The same, only with `music.json` `pile_on_end` (off: Orb has not heard the sting over the run-over sound) |
| A knock-out is taken back (two PCs: a late press) | The sting stops and the fight loop comes back up |
| The menu over a match | The menu loop; the fight is held silent and comes back |
| Pause | The music carries on (`direction.md` 6.5) |

Volume: a "music" group on the Music bus (`AudioVoices.set_user_volume("music", ...)`); UI's Settings row is still to add.

## Putting your own tracks in

Name the files `menu`, `fight`, `fight_intense`, `start`, `end`, as `.ogg`, `.wav` or `.mp3`. Each is taken from the first place that has it:

1. **`user://music/`**, for a built game: no rebuild. On Windows `%APPDATA%\Godot\app_userdata\Orb Combat EX\music\` (a project run uses `Orb Combat EX dev`).
2. **`audio/music/tracks/`**, for the project. **Committing a track to the public repository publishes it: that needs Orb's yes** (Legal, RL-306). Until then it stays local: a `.gitignore` there keeps `.ogg`, `.wav` and `.mp3` out of git, so after the yes it is `git add -f`. A package built from the commit does not carry an ignored track; `user://music/` is the way to hear one meanwhile.
3. The placeholder.

- `fight_intense` must be the **same length and tempo** as `fight` (stems from one take). If you give a `fight` track alone, our layer is not used; the track itself comes up 2 dB when the fight is hot.
- A loop is the whole file unless `music.json` gives `loop_start_s` and `loop_end_s`.
- Levels: `gain_db` per cue in `music.json`. `node audio/tools/music_check.mjs FILE.wav` reports loudness, tempo and loop points.
- Only Orb's own Suno downloads (paid plan) or own recordings, never other people's music.
- Suno takes: keep the untouched original in `audio/music/incoming/` with its record, listen and run a music-recognition check, and ship only a processed copy (`audio/music/README.md`; Legal's list is `docs/legal/suno-music.md`, RL-306: it also needs a line in a package's `NOTICES.txt` and an `asset-origins.md` row).

## The placeholders, and AI disclosure

`audio/music/placeholder/`: five short tracks made by `audio/tools/render_music_placeholders.gd`. Our own tune (the town-band hook), synthesised instruments, nothing sampled or quoted; **the code is AI-written and no person played them**. `audio/music/NOTICE.txt` says so (Legal's words, RL-304). Menu 12 s: the hook on brass over a tuba oompah, ending in the tuba's joke. Fight 10.7 s: gallop riff, bass, drums. Its layer: double kick, twin-lead hook, brass stabs. Godot imports them compressed (about 0.4 MB in a build). They are **placeholders**: short, so they will tire quickly.

## How it works

`audio/audio_score.gd` (`AudioScore`) reads the sim and its events, never writes them, and sends a cue with a `music` word only when something changes (at most a few a minute in computer matches). `audio/audio_music.gd` (`AudioMusic`), made by `AudioVoices` only while the switch is on, plays the loops (the fight and its layer through one `AudioStreamSynchronized`). The menus call `AudioVoices.music_screen("menu" | "fight")`.

## Checked

`audio/tools/score_check.gd`: off makes nothing; the tracks load and the two fight layers match; the match's words; on the engine's own mixer (dummy driver) the menu loop plays at -25.5 dB RMS, the fight at -24, the layer comes in live, the volume setting silences it, a duck takes 8 dB and gives it back, a file in `user://music/` is taken; the state hash is the same with the music on or off. Effects peak around -5 to -12 dB, so the music sits about 10 dB under them. Not tried: the web build, a real device.

## Gaps

- No lower mix or filter in the pause menu or in the knock-out's slow motion.
- Nothing quantised to the bar: the layer fades, the stings fire on the moment.
- Real stems and longer loops come with Orb's takes.
