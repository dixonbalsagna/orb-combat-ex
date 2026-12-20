# Animation quality as a setting of its own

For Performance's Light plan (`docs/perf/light-setup-2026-12-20.md`). Render only; outside the sim's hash.

## The setting

Today `render/core/main.gd` picks the animation level from VFX: `low` when VFX is LOW, else `high`. `medium` and `minimal` are never picked.

- `RenderAnim.quality_pref` (default `""`): the player's own level, a name from `data/anim/quality.json`. With `""` the level follows VFX as today. A name that doesn't exist is no setting.
- `RenderAnim.quality_for(vfx_low)`: the level main.gd sets each frame.
- The Performance row sets `quality_pref` (UI's code); the one-line change in `render/core/main.gd` is `grant-main.patch` (Rendering's file).

## What it costs, measured

`render/anim/tools/level_bench.gd`: the same seeded Pile-On match (seed 4, two computer seats, about 3 pack bodies on show), 1,500 ticks, 7 rounds alternating, the minimum of the rounds, on this PC with no other captures running. The solving of every body in a frame:

| Level | us a frame | against high |
| :--- | ---: | ---: |
| high | 521 | |
| low | 474 | -47 |
| minimal | 478 | -43 |

- The whole animation solve is about half a millisecond a frame here. On the laptop class (2.2 to 2.6 times slower) that is 1.1 to 1.4 ms, and `low` takes about 0.1 ms of it.
- `minimal` costs the same as `low`. All it adds is dropping the ragdoll (the flail, the tuck and the hit kicks), the layer Orb asked for most, for nothing measurable. **Light should hold `low`, not `minimal`.**
- So the 2 to 3 ms Performance's table gives for "VFX LOW plus animation `minimal`" is VFX's; animation's part is about 0.1 ms.

## Pack bodies at `minimal` when far

Built in the scratch tree and measured, then dropped: seats at `low` and every pack body at `minimal` read 493 us a frame, and with only the bodies more than 6 body heights from every seat 487. Against `low` alone (474) that is no saving inside the bench's noise (about 40 us), so nothing is added. The numbers are in this note so it isn't tried again.

## Checks

`_test_quality` has three new rows (follow VFX with no setting, a level held whatever VFX is, a name that doesn't exist). The push set: 0 failed.
