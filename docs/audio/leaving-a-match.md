# Leaving a match: no sound outlives it (Audio and Music, 2026-12-25)

Playtest of 779a173d, row 13: the "steady rhythmic ocean noise" after a match was left. Made by code written with AI.

## Cause

The one loop with no safety was the **wind** (`audio/audio_scene.gd`; its slow gusts sound like surf). Every other loop of the fight's must be kept fed or it fades out. A held game runs no ticks, so nothing told the wind to stop and nothing told it to carry on: it played at its last level behind the pause card, the result card and the main menu. The biome beds (`audio/audio_world.gd`, off) had the same hole.

## The rule now

- **Every looped sound must be kept fed** (`AudioCues.LOOP_KEEP_TICKS`), or it fades out in 0.2 s after 0.6 s of silence from the game (`AudioCues.LOOP_TTL_MS`). Wind and biome beds now follow it. When the ticks come back, it comes back where it was.
- **A loop started again in its group** (a new match) fades the old voice over 0.2 s. It used to take the same player and cut it.

One change to hear: the wind now also fades while the game is **paused**, and returns on resume.

## The loops, and the ways out

| Loop | Held or left |
| :--- | :--- |
| Wind; biome beds | fade (new) |
| Struggle beds, coil hum, snap hold, beam trial drain and pressure, skid tear | fade (as before) |
| Music | follows the screen (menu or fight), as before |

`audio/tools/leave_check.gd` walks the ways out through the game's own menus and cards: the pause card, Main menu, Back, New match, the match's end and its card, Play again; and with `lan_play` on, the friend leaving, the host leaving, a lost connection and leaving after the result. It asks the voices which loops can be heard and reads the Ambience bus itself: 0.0000 in the menu, and above 0.0005 in a match so a quiet reading is not a deaf one. **Quit** closes the program, so there is nothing to fade and the check can't walk it.

## Add a loop

Give it `loop`, `ttl_ms = AudioCues.LOOP_TTL_MS`, and send a `feed` cue at least every `LOOP_KEEP_TICKS` while it should be heard.
