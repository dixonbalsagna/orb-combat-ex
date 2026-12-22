# rocks-from-ground: the orbiting rocks come up out of the earth (off; compiled, rows pass, never seen)

Orb, 21 December: powerful forms made rocks orbit the fighter, but they seemed to spawn from the feet. Wanted: they come up out of the ground around the fighter at different spots, with dust and a mark left behind, rise and join orbit. Today's code does grow them from the feet (`rocks_view.gd` scales each orbit offset by the rise, so at zero it is at the feet).

**Status:** compiles, and its rows pass headless with the old rocks rows (22 December 01:45). Not seen on screen, no flash reading, the full effects_check not run with it. The data validator passes with its data and schema. Off by `data/vfx/power.json` `ground.enabled` 0: with it off the rocks behave as before.

## What one rock does

| Step | Share of its rise | What you see |
|---|---|---|
| Takes a spot | start | A dry place on the ground 1 to 2 body heights to one side, a little behind the fighters' line. A small dark hole and a first puff. |
| Trembles | first 35% | It works out of the dirt and shakes in place. |
| Lifts | to 65% | Straight up about 0.6 of a body height, with a puff as it leaves the ground. |
| Swings in | rest | Across into its own place in the loose cloud, then drifts as today. |
| The power goes, or the fighter moves fast | | It drops where it is, lies about 6 seconds, then sinks into the ground. No fade. |

The whole rise is 1.8 s (`rise_s`), the pieces starting one after another. The spot stays put if the fighter drifts while rocks are still coming up. Holes stay, up to 48, oldest dropped first.

**The ground's own pieces.** Each takes the colour and thickness of the ground it came from, from `data/vfx/ground-breaks.json` when that park is in (rock is a lump, ice a thin shard, soil a clod; kinds in docs/vfx/ground-breaks.md). Without it, today's three earth tones.

**Kept as before:** the same counts and tiers (5 at tier 3, 10 at tier 4), a loose uneven cloud and never an even ring, the same slow drift, nothing over the water or when charging, hidden or transforming. Reduced mode: no shake, smaller puffs, no bob. Presentation only: reads the sim, writes nothing.

## Apply

`git apply docs/vfx/pending/rocks-from-ground/rocks-from-ground.patch` (rocks.gd, rocks_view.gd, vfx_hub.gd, power.json and its schema; the schema line needs Tools' grant), then `git apply docs/vfx/pending/rocks-from-ground/rocks-check.patch` (its rows, `render/vfx/tools/rocks_ground_check.gd`; the rows passed, the file as cut out on its own has not been run).

## Before it can be turned on

1. Run the whole effects_check with it in. Held by its rows now: ten spots, dry, 1.02 to 1.88 bodies out and behind the line; a hole and two puffs each; a piece starts in the dirt and ends in its orbit place; a dash drops all ten, they lie unfaded and are gone after lie and sink; same seed, same spots; nothing the sim hashes is written.
2. Look at it: a side-by-side against today (the look gate) and the flash reading in both modes.
3. Judge by eye: the rise time (it can't be hurried much or the three steps blur), the hole's size, and whether rocks lying after a dash read as litter.
4. Not handled: a hole stays drawn at its old height if a later blow digs the ground under it.
