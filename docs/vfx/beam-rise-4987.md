# What brightens at tick 4987 (signaturedummy, RIVAL v REFERENCE)

VFX, 2026-11-30, the EP's scope. Paper and readings: nothing was built. Main 3b566948, web build, 960x540, seed 12345. Scratch tools only.

## Short answer
**Not the beam.** At 4987 the struggle ends, the winner's beam is born, a crater is dug and the screen shakes. With the beam's body, its head, the clash view or the effects layer switched off, the brightening is unchanged. A slower beam rise would change nothing.

**Which mode.** Camera's split (`docs/camera/runs/23aa0098/signaturedummy/`) is of the **normal** clip, not Reduce flashing. Its "rest" is everything not explained by camera motion, so the ground's glow was counted there with the beam.

## What brightens (tick 4986 to 4987)
Pixels brighter by more than 0.05 / 0.10 of linear luminance, at 480x270 (129,600 pixels).

| Switched off | Normal | Reduce flashing | Layer's owner |
|---|---|---|---|
| nothing | 38,600 / 28,300 | 25,100 / 13,300 | |
| **ground heat** (the groove's glow) | **19,400 / 13,000** | 25,100 / 13,300 | Rendering (`impact_fx.gd`, terrain shader) |
| beam body | 39,000 / 28,600 | 25,300 / 13,400 | Rendering's `beam_view`, VFX's look |
| beam head | 38,600 / 28,300 | 25,100 / 13,300 | VFX |
| clash view | 39,900 / 28,800 | 26,800 / 13,900 | VFX |
| effects layer | 38,900 / 28,200 | 25,500 / 13,200 | VFX |
| camera movement (`nocam=1`) | 34,300 / 21,000 | 23,700 / 10,000 | Camera |
| panel strip (`nopanel=1`) | 38,600 / 28,300 | 25,300 / 13,000 | Camera |

- **Normal:** about half is the **ground's heat glow**: the new beam scorches its path and the glow appears at full in one tick. Most of the rest is the picture itself moving (the shake) and the crater's new ground.
- **Reduce flashing:** the glow is not drawn there at all (`RenderLook.HEAT_CALM` 0). What brightens is the world moving: about as many pixels darken as brighten.

## Does Reduce flashing already slow the beam?
Yes. A calm beam rises over 0.3 s instead of 0.1 s (`VfxBeamLook.calm_rise`, used by `BeamView.strength`), at 0.86 of its strength. It does not matter here, because the beam is not the change.

## The second, read whole (ticks 4841 to 5040)
Primary / area 15% lower / 2 s memory.

| Variant | Reading |
|---|---|
| Normal, as it is | 2.5 / 2.5 / 3.5 FAIL |
| Normal, a new groove's heat grown in over 12 ticks (hit-stop ticks too) | **3.5 / 3.5 / 3 FAIL: worse** |
| Normal, no heat glow | 2.5 / 2.5 / 1 PASS |
| Reduce flashing, as it is | 1.5 / 1.5 / 1.5 PASS |

A partial window (200 ticks), one reading each: not a full-clip verdict.

- Growing the glow in made it worse: the same tick then reads as a darkening (the shake and the crater), and the glow arrives afterwards as one more change.
- Taking the glow out passes, but it is a look change to the destruction (Rendering's, and Orb's taste), not something to slip in.

## Recommendation
- No park for a slower beam rise, and none for a slower glow.
- If the normal clip still matters, the one lever that read better is the **glow's strength in the tick it appears**: Rendering's, with a look gate.
- For the friends' reading with Reduce flashing on, this second passes on today's main. Re-read the full clip before spending more on it.
