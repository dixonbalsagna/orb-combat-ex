# held-turn: the retake says when the world turned under the held camera (Rendering, 2026-12-12)

**Ready to land, both patches together.** Cut on main at `f9cf66059`. Nothing in play changes: the hook is started only by `flashcap=1`, which no build players get offers.

| Patch | sha1 | What | Whose |
| :--- | :--- | :--- | :--- |
| `held-turn-hook.patch` | `a5cc3eb8a2e0` | `render/tools/flash_capture.gd`: with the camera held, how many degrees the world has turned since, each tick | Rendering |
| `held-turn-tools-grant.patch` | `95b2702dba27` | `tools/flash/capture-web.mjs` keeps it in `clip.json`; `held-camera.mjs` says it; seven self-test rows; a line in `flash-check.md` | **Tools: needs a grant** |

## Why

The retake holds the camera, not the world. In a one-on-one the fight's line turns on the planet as the fighters fly apart, and the ground turns under a held camera. A held reading that stays high there may be that turn, and the route would send it to the effect's owner first.

## What it does

When a held reading stays over our gate, the line adds how far the world turned in the seconds the held clip was over:

> the world turned 28.4 degrees under the held camera: this may be the turn, not an effect

- **It is never a pass and never another route.** The clip stays FAIL, the exit code stays 1, and the route still takes the two readings and nothing else. A self-test row holds that.
- Under one degree, or with the held reading at the gate or below, it says nothing.
- On a build whose hook doesn't report the turn, it says that instead of staying quiet.
- `routes.json` has the number for every row as `worldTurned`, or null when it isn't reported.

The angle is read from the ground as it is drawn at the camera's own column, so a fight's line that only slides along itself counts as no turn.

## The proof: one run, the case that misled me

The transform clip at 960 by 540, whole tool, about 7 and a half minutes:

    transform-reduced 960x540: FAIL stands (3); camera held from 188, 1155: 3 -> the effect's owner first;
    scenery alone 2.5 in the clip's failing seconds (2.5 outside them, not this failure);
    the world turned 28.4 degrees under the held camera: this may be the turn, not an effect

Exit code 1. Since the hold at 188 the world is still until tick 246, then turns 45 degrees by 342. At the second hold it starts again from 0.

Self-tests: held-camera 67 of 67; the flash, run-pixels and nightly ones and the workflow check pass.

## Not covered

- It says the world turned, not how much of the reading the turn made.
- No Pile-On clip was taken again with it.
