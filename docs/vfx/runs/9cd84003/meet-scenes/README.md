# meet-scenes: the posed sends into buildings, for the flash reading (RL-473) and the first look

Nine scenes in Tools' `flash_worst.gd`, so its native capture can take them (ADR 0016). **Posed, not reached by play.** The meet on and the walls off, as the next copy has them; VFX's destruction off as the game has it.

Needs docs/vfx/pending/meet-fx applied first, and Simulation's meet-without-walls.

## Apply (grant: Tools' file)

`git apply docs/vfx/pending/meet-scenes/meet-scenes.patch` touches `tools/flash/flash_worst.gd` only, and goes in one commit with docs/tools/pending/meet-scenes-selftest. The scenes are not in sources.json: each runs only when `--only` names it.

## The scenes (tier 4; the send leaves at tick 60)

| Scene | Touch-down | Send | What it meets |
|---|---|---|---|
| hithouse | 3 (the default) | aimed smash | eight houses in a row |
| hittower | 3 | aimed smash | one tall tower, held in it |
| sentchain | 3 | aimed smash | six towers, a bounce off the last |
| sentembed | 3 | aimed smash | through two, held in the third |
| sentbounce | 3 | aimed smash | through two, knocked back off the third |
| sentglance | 3 | aimed smash | a bounce, then a glance |
| sentrow | 1 | straight, speed 4200 | seven houses |
| sentknock | 1 | straight, speed 2500 | five houses |
| sentrowfast | 1 | straight, speed 9000 | 13 houses: the worst case for the pieces |

Aimed smashes are the director's own (`WorldBrunt.aim`). Straight sends start beside a house that stands across the fighting line: on touch-down 3 none does at the start of a match, which is why they use touch-down 1.

## Leave the first 40 ticks out of a reading (`--skip=40`)

The first frames are the scene moving the fighters and the camera into place by hand (frame 3 changes 70% of the picture): they are not play, and they swamp the reading (the embed's main count read 2.5 with them and 0.5 without). The tool's own `--skip=40` leaves them out.

**The skip never touches a hit.** The send leaves at tick 60, and each scene's first building hit lands later still:

| Scene | First hit, tick | Scene | First hit, tick |
|---|---|---|---|
| hithouse | 92 | sentglance | 124 |
| hittower | 85 | sentrow | 64 |
| sentchain | 62 | sentknock | 67 |
| sentembed | 68 | sentrowfast | about 63 |
| sentbounce | 73 | | |

Frame `n` of a capture with `--skip=40` is tick `n + 40`.

**sentembed in reduced reads area 12.5 with the meet on or off**: at ticks 65 to 67 a nearer tower passes in front of the camera in the right half of the split screen and its see-through screen covers that half. It is the wall look (Rendering's), not the meeting or its pieces.

## Words

`--meet=off`: the same sends with the sim's meet and the look off (the "before" of a side-by-side). `--look=off`: the meet on, VFX's pieces off (the control that says what is theirs). `--walls=on`: with the walls on too.

## The capture

`node tools/machine/window-guard.mjs --limit 900 --proof <proof.json> --tier low -- --path . --script res://tools/flash/flash_worst.gd -- --only=<scenes> --capture=<dir> --modes=normal --sky=noon --skip=40 --out=<dir>/runs`

then each clip folder through `node tools/flash/native-read.mjs <dir>/<scene>-<mode> --proof <proof.json>`. The run files under `--out` carry each scene's event counts: a scene whose counts show no building hit is not a reading.
