# name-the-mode: three of my checks name "horde": false (Audio and Music, 2026-12-12)

Brief: the EP. In Orb's full state `--lan` turns Pile-On on in the data, so a setup that names no `"horde"` plays a Pile-On, and a Pile-On never ends with a KO. Built on main 9099526d9, applies to 9173d4ef1. **Test: your hypothesis holds for `host_check` and for two more; the rest of the failures have other causes (below).**

## The change (`name-the-mode.patch`, sha1 80d03427594a, +8 -8, 0 CRLF, three of my checks)

Every `SimCore.newMatch` in them names `{"horde": false}` in its setup: `host_check.gd` (2 places), `beam_sound_check.gd` (2), `coop_check.gd` (4). Nothing else changes; on main's data (horde off) it is the same match as before.

## Proof (Orb's full state = the 20 trial rows plus `--lan`'s three, from Simulation's flip scripts; 600 s limit on each check, one Godot at a time)

| Check | Before, Orb's state | With the patch, Orb's state | With the patch, main's data |
| :--- | :--- | :--- | :--- |
| host_check | hangs (stopped at 600 to 900 s) | **0 failed** | 0 failed |
| beam_sound_check | 2 rows fail ("a fired beam: 0 carry-on end ..." and the stream's) | **0 failed** | 0 failed |
| coop_check | hangs (stopped at 600 s) | no hang; **4 rows fail, 2 script errors** (see below, not the horde) | 0 failed |

## What else fails in Orb's state, and the trial row that causes each (my other checks; found by putting one row back at a time)

| Check | Rows | The trial row | Evidence |
| :--- | :--- | :--- | :--- |
| brawl_check | 7: the wind-up and double-hit rows ("a 12-tick wind-up is the medium's gather at its own length", "a plain light's pose lets go: a dry tick", "an opening while the launcher rests ...", 4 more) | **music** (`audio/data/music.json`) | with only the music back off: 0 failed. The music's cues join the cue list those rows read, so "one cue" becomes two. |
| carry_check, moments_check | exit 1 | **music**, same cause | pass with music off (horde on) |
| snap_check | 2: "the well off, the snap's sounds on: none of them" and "the match sounds the same with them on or off" | **well** (`data/fight/well.json`) | passes with only the well off; the rows assume it off |
| tug_check | 9 rows ("no cue from any of them", "after the end nothing more sounds", the drone rows ...) | **beam_trial** (`data/director/interrupts.json`, `space.enabled`) | passes with only that key off |
| coop_check | 4 rows ("a plain surge: a sharp tok at the pusher", "a sharp surge: nothing added here", "a refused press: the dull knock", "none of the five cues makes a sound") plus **2 script errors** | **beam_trial**, same key | passes with it off (the two script errors too) |

**Not mine:** the 2 script errors in coop_check (`Invalid type in function 'balSpeed' ... Fight` at `sim/core/cross.gd:190`, `fireAt`) come from sim code in a two-fight match with the beam trial on. That is Simulation's file, or Netcode's two-fight set (Simulation's call); I did not look into it. My rows would pass without it, but with the trial row on the errors are real.

None of the others is a fault in the game: each check's rows assume a switch off (as in your finding). I have not changed them. The same fix applies (each row sets the switch it assumes: the music's `score.force = 0`, the well's and the beam trial's own keys), and I can park it as `name-the-switches`; say go.

## Not changed / not proven

No sim file, data or schema touched. Checks run: 15 of my 21 in Orb's state in the first sweep, then the failing ones again with rows put back; `warm`, `warm_async`, `horde_sound`, `tone`, `chunk`, `scene` were run earlier in Orb's state and pass (`warm_async` once failed a timing row under load and passed the rerun).
