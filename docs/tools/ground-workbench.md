# The ground workbench: judging broken ground without a match (Tools, 2026-12-21)

Every kind of ground the planet has, hit by every kind of blow, at fixed places, on one sheet per blow, before and after a change. The work it serves: [planet-and-ground.md](../ep/proposals/planet-and-ground.md).

**State:** the determinism check has run. **The pictures have not**: they need a window, so the script's row in `tools/machine/window-allow.json` has to land first. Script and row are parked in `docs/tools/pending/ground-workbench/`.

## What is staged

| Blow | What is done, with World's own functions |
| :--- | :--- |
| `stomp` | a power-up's crater |
| `slam` | a body thrown into the ground, shaped by what is there |
| `skid` | a body sliding until it stops |
| `trench` | a beam's strip, ending in its strike crater |
| `beside` | an older crater, then a bigger one into its side (the picture everyone aims at first) |

The kinds of ground are read off the planet: for each look (`paving`, `rock`, `sand`, and so on) the middle of its widest dry stretch, clear of buildings where there is one. At seed 12345 on today's planet:

| Found | Not there |
| :--- | :--- |
| paving, rock, soil, sand (only 128 units wide), snow, mud, turf, litter, crust, shingle (snow, litter and crust only among buildings) | ice, frost, rubble, ash |

Places within 6,000 units of each other are struck in separate matches, so one blow's mark is never in another's picture. Narrowing a run does not move a blow.

Three views of each, with the game's own camera put by hand: **close** (about three crater radii), **fight** (4,000 units) and **high** (24,000). One fighter stands beside the damage for scale.

## Run it

In an imported tree. To judge what Orb sees, apply Orb's switches to a scratch clone first (`node tools/orb-state.mjs <clone>`), and do the same to the before tree and the after tree.

The same blow gives the same ground (headless, about a minute):

```bash
bash tools/godot-run.sh --class short --path . --script res://tools/ground/workbench.gd -- --check --out=<dir>
bash tools/godot-run.sh --class short --path . --script res://tools/ground/workbench.gd -- --check --against=<dir>/ground-marks.json
```

The first line does every blow twice in one process. The second compares a later run, or another tree, with the first. Exit 1 if any place differs, **or if a blow left the ground as it was**.

The pictures, through the window guard (the desktop stays untouched):

```bash
ORB_RUN_DATA=<scratch> node tools/machine/window-guard.mjs --limit 600 --tier high --proof <before>/proof.json -- --path . --script res://tools/ground/workbench.gd -- --capture=<before>
```

Then, in the changed tree, the same with `--capture=<after> --before=<before>`. Each run writes `sheet-<blow>.png` (a row for each kind of ground, the three views across, before beside after) and every picture full size.

Narrow a run with `--only=rock,sand`, `--blows=slam,skid`, `--views=close`. `--power=1..4` sets the tier (default 2), `--seed=N` the planet.

## What to ask of a sheet

| View | Question |
| :--- | :--- |
| close | Does it break like this place? Does the crater wall say what lies under it? Do the older and newer craters' layers line up? |
| fight | Can you tell the five blows apart, and this ground from that one? |
| high | Does the planet still show the mark, in the same shape? |

## What it does not show

- **Motion**: dust, flying pieces and water are stills after they settle (4 seconds of effects, 10 of water).
- **What builds up in play**: ground that fills back, fire, falling buildings, the director's choice of blow.
- **Planet settings** that are not switched on in the tree.
- **A verdict.** It puts the ground in front of someone; a person still looks.

## Checked so far

On a09ff0120 plus the parked files, seed 12345, tier 2: 65 marks (10 places and 3 matches' whole states, for each of 5 blows), 0 differing between two runs in one process, every blow leaving a mark. A rock slam run alone, in another process, matches the full run. A tier 3 slam against a tier 2 file is reported as differing. Same PC only; a second PC has not run it.
