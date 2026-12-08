# The transform scene keeps its own opening (window 9b)

**Problem.** On the 9b tree, `flash_worst` + `check-log` fails twice: the transform scene shows 2 transforms and needs 4, in both modes. No run is over a cap. The two fighters lock into one unbroken brawl from about tick 420, so the forms made ready at ticks 500 and 1000 are never taken.

**Fix.** The transform scene, and only it, plays on the opening it was written on: `planet.json` `touchClear` is set to 0 in memory before the match is made, which is what `WorldPin.oldOpening()` does. Every other scene gets the data's own value back. No data file or sim code changes.

**Why this and not the other two options.**
- Earlier ready ticks depend on how the fight happens to run, so the next window can break them again.
- Forcing the fighters apart writes more into the sim than the scene does now.
- The pin keeps the town in the scene (26 building falls), so it does not trade one thing on screen for an empty stage. Transforms on the shipped opening are still counted by the 20 `ai` runs of each mode (2 to 4 transforms each).

The web hook cannot call `WorldPin` (the web export leaves `sim/world/tools/` out), so both files carry the same few lines.

## Patches: land both in one commit

| File | sha1 | Changes |
|---|---|---|
| `w9b-flash-transform.patch` | 6168e366157f | `tools/flash/flash_worst.gd`, `tools/flash/selftest.js` |
| `grant-rendering-flash-capture.patch` | 5084d83d34ed | `render/tools/flash_capture.gd` (Rendering's; Rendering said yes, via the EP) |

The self-test now checks that both files hold the same `_stage_opening` and call it before the match starts, so landing one patch alone fails CI.

## Run records (land-w9b 8e27bc400)

Headless, below normal priority, fresh run data.

| Check | Without the patches | With both |
|---|---|---|
| transform, seed 12345, normal | 2 transforms | **6** |
| transform, seed 12345, reduced | 2 transforms | **6** |
| `flash_worst` + `check-log`, 82 runs | exit 1: the 2 problems above, 0 over a cap | exit 0 |
| `window-check.mjs` | not run | ok, 10 of 10 windows |
| `selftest.js` | not run | ok, 103 checks |

- Transform ticks with the patches: 60, 241, 554, 555, 1320, 1476.
- 79 of the 82 run files are byte-identical with and without. The other three:
  - the two transform runs, as intended;
  - `flash-collapse-normal.json`: one source's size weight at tick 91 differs in the fifth decimal, with the same events, asks and grants. It runs straight after the transform scene in one process. Run alone (`--only=collapse`), both modes are byte-identical with and without the patches, so it is carry-over between scenes, which was there before.

## Web clip

A web export of 8e27bc400 with both patches, captured through the guarded launcher (`tools/flash/capture-web.mjs`, page `/play/?flashcap=1`, 960x540, 1500 ticks, below normal, 25% CPU cap, 1000 s limit). The launcher saves frames but not events, so a scratch copy of it also kept the game's own event log; nothing in the park changed for this.

| Mode | Frames | Transforms (needs 4) | Ticks | Building falls | Capture time |
|---|---|---|---|---|---|
| normal | 1500 | **6** | 61, 242, 555, 556, 1321, 1477 | 26 | 132 s |
| reduced | 1500 | **6** | 61, 242, 555, 556, 1321, 1477 | 26 | 132 s |

This is the same match as the headless run (the web log numbers each tick one higher). Not run: the pixel analyser on these frames, and a transform clip with the nightly's address words (the nightly does not capture this scene).
