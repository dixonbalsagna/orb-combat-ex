# pileon-town-night-1p went over the flash gate with 498d41eb7 (Camera, curve-one)

Bisect for the EP, 2026-12-16. Record only: no patch, nothing fixed.

**First commit over the gate:** `498d41eb7`, "Camera: one player's calm picture places him where he is drawn on the globe, as two players' does" (curve-one, on main 2026-12-15). **Owner: Camera.**

**It is that change at HEAD too.** On `9762c4f64` with `POC_CURVE_ONE` set to `false` (`render/camera/camera_params.gd`), the same window reads 2 and passes. With it on, HEAD reads 3.

## What fails

- Only at 1024x768, full scale: **3**, against our gate of 2.5 (the standard's limit is 3). The worst second starts at tick 66.
- Half scale there reads 2. At 960x540 the whole clip reads 1 on HEAD.

## Readings

Worst of the two scales at 1024x768 unless it says otherwise.

| Commit | What was read | Reading | Verdict |
| :--- | :--- | ---: | :--- |
| `9762c4f64` (HEAD) | whole clip, both sizes | 3 | over gate |
| `81cd4dded` (the clip's first commit) | ticks 1-240 | 1.5 | pass |
| `925f5ef0a` | ticks 1-240 | 1.5 | pass |
| `12252b9af` | ticks 1-240 | 2 | pass |
| `1d9f064e0` | ticks 1-240 | 2 | pass |
| `e3e80b84d` (parent) | ticks 1-240 | 2 | pass |
| `e3e80b84d` (parent) | whole clip | 2 | pass |
| `498d41eb7` | ticks 1-240 | 3 | **over gate** |
| `f25c6dcac` | ticks 1-240 | 3 | over gate |
| `2d1bf3c78` | ticks 1-240 | 3 | over gate |
| `9762c4f64` with curve-one off | ticks 1-240 | 2 | pass |

## Notes

- The gate run for curve-one read flash on a staged climb (`docs/rendering/runs/d54e9dd86/pitch-ease-reveal-high`), not on this clip.
- The reading rose from 1.5 to 2 somewhere after `925f5ef0a` and by `12252b9af`. It stays under the gate and was not chased.

## Method

Each commit was exported to the web from a scratch clone in Orb's state, as that commit defines it, and read with HEAD's flash tools through the capture launcher: one capture at a time, below normal priority. The search ran over the 77 commits between `81cd4dded` and HEAD that can change a build.
