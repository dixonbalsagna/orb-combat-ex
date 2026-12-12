# pileon-clip-8: the one-player fast flight joins the flash clips (Rendering, 2026-12-12)

**Needs a grant from Tools:** all three files are theirs. Nothing in the game changes.

| | |
| :--- | :--- |
| Patch | `pileon-clip-8.patch`, sha1 `8c5713f5204d` |
| Lands after | Tools' `docs/tools/pending/capture-words/` (`f2ceefa26e52`). It is cut on top of that, on main at `d7d4b2d20` |
| Files | `tools/flash/sources.json` (the entry), `tools/flash/held-camera-selftest.mjs` (its list goes from seven clips to eight), `docs/tools/flash-check.md` (one line) |

## The clip

`pileon-flight-1p`: scene `pileon1`, seed 6, `planet=7&touch=3`, 1,500 ticks, Reduce flashing on. **Expected to fail. Owner: Camera, GB-025.**

| Size | Full scale | Half scale |
| :--- | ---: | ---: |
| 960 by 540 | 2.5 | 2 |
| 1024 by 768 | 2 | **3**, over our gate of 2.5; the worst second starts at tick 588 |

- These are `run-pixels.mjs`'s own readings, taken on main at `d2df50811`. With Camera's windup-nod and focus-ease, which have since landed, all four are the same.
- With the camera held, the failing size reads 1. That is why it is Camera's.
- It carries no `sky` word: it plays under the place's own sky, as it did when it was found.

## What it is, and isn't

**It was picked because it fails.** It watches one known fault, so that the day Camera eases this flight we see the clip pass, and if it gets worse we see that too. **It says nothing about how often one-player play goes over the gate.** The other two one-player clips were picked for their place and hour, and both pass.

It fails by one reading of four. A small change to the fight could make it pass without the camera being any calmer, so a pass should be checked against ticks 588 to 626 before GB-025 is closed.

## Checked

That the patch applies on top of `capture-words`, by building it there. **The self-test has not been run**, because of the quiet window: `node tools/flash/held-camera-selftest.mjs` takes a few seconds and needs no build.
