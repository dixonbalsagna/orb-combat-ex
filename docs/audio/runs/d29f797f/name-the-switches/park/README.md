# name-the-switches: six checks set the switch their rows assume, and say what the switch changes (Audio and Music, 2026-12-12)

Brief: the EP. Orb's full state (the 20 trial rows plus `--lan`'s three) fails six of my checks because their rows assume a switch off. The condition: where a row can hold with the switch on, add that arm too. Built on main d29f797f2 (name-the-mode in).

The EP said five checks; it is six (brawl, carry, moments, snap, tug, coop). `snap_check` also needed what name-the-mode did, because its matches name no mode.

## What each does (`name-the-switches.patch`, sha1 7759a1a33e81, +246 -10, 0 CRLF, six checks; no other file)

| Check | The trial row | The rows now | The arm with the switch on |
| :--- | :--- | :--- | :--- |
| brawl_check, carry_check, moments_check, tug_check, coop_check | **music** (`data/music.json`) | `tick()` reads the sounds without the music's cues (`c.music` non-empty), which ride on the same list | `_music_arm`: the same tick with the music on and off gives the same sounds in the same order and the on adds music cues only (at least one). Sounds compared: sound, level, pitch, class. |
| tug_check, coop_check | **beam_trial** (`interrupts.json` `space.enabled`) | `cues.beamtrial.force = 0`: the trial's sounds, and its bend of the struggle's bed by who is winning, are beam_sound_check's | `_trial_arm`: the staged struggle, pulse, surges and end give the same sounds in the same order with the trial off and on, once the trial's own sounds and beds are set aside. Levels and pitches are not compared (the trial bends them on purpose). |
| snap_check | **well** (`well.json`) and the horde (`--lan`) | the "well off" rows now say `"well": false`, and its matches say `"horde": false` | the well on, the snap's sounds switched off: none of them sound (new arm in "the well off") |

All of this is in the checks; no sound, no data, no code changes.

## Proof (one Godot at a time, 600 s limit on each)

| | Orb's full state | Main's data |
| :--- | :--- | :--- |
| snap, brawl, carry, moments, tug | all exit 0, 0 failed, 0 script errors | the same |
| coop | 0 failed; **2 script errors**, `Invalid type in function 'balSpeed' ... Fight` at `sim/core/cross.gd:190` (Simulation has it: a shot sent across to the other pair is never made, in a two-against-two fight with ballistic shots on) | 0 failed, 0 script errors |

Before: Orb's state failed brawl 7 rows, carry 2, moments 3, snap 16 (2 once the horde was named), tug 9, coop 4 plus the script errors.

**The controls** (the fault put back, Orb's state): with the music arm's "on" side made music-off, `brawl_check` fails the arm ("2 sounds, 0 music cues"); with the trial's own sounds no longer set aside, `tug_check` fails its arm (19 sounds differ). The rows themselves already failed before this patch with the switch on (above).

## Not proven

- The coop arm compares one sound (the staged cues give one in that check), so it is a thin row; tug's compares 19.
- coop's 2 script errors are the sim's: this patch cannot clear them, and CI will count them in Orb's state until Simulation's fix lands.
- Nobody listened: these are checks.
