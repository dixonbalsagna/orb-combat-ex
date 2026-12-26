# A beam with Reduce flashing on (RL-529)

One signature beam by itself was over the published flashing limit, one on one and in Pile-On. Nothing here changes with Reduce flashing off.

## The condition

"A beam is on": a beam or a beam struggle is in the sim, or was within the last `calm_beam.hold_s` (0.5 s). `VfxHub.beam_calm()`.

## What changes

| Piece | With Reduce flashing on |
|---|---|
| Air scar | Not drawn |
| Beam body | Drawn at `calm_beam.strength` of the calm form; never leaves in one frame: it narrows to `thin` of its width over `out_s` and goes out over the last part |
| Splinters off a body in a beam | None, at the touch or after |
| A hit's outline and body tint | None while a beam is on |
| Sim sparks, rings, ripples, after-images | `mark_alpha` of their strength, coming up over `mark_rise_s`, while a beam is on |
| A struggle's end burst | Calmer (docs/vfx/struggle-end.md) |

Numbers are in `data/vfx/energy.json` under `calm_beam`.

## Files

`beam_view.gd`, `particle_view.gd` and `fighter_view.gd` are Rendering's.

## Blows, at all times (patch two)

Both plain brawls read over with no beam anywhere. With Reduce flashing on, always: a struck body's outline does not light (the tint stays), sparks are fewer, shorter, dull chips with nothing lit on their first frame, and rings born at one place within a second share the first. The outline stays dark whatever the number says. One number sets the strength of sparks and rings: `calm_hits.calm` in `data/vfx/energy.json` (1 the calmest, 0.5 half way, where rings are no longer shared below it).

## Deep colour for a calm beam (RL-529, calm-deep)

The lone beam still read over at ticks 361 to 448. Tools' reader and a change map showed why: the beam's end goes down only once; the extra flashes come from the camera sliding a light tube over dark ground while the beam holds. So a calm beam is drawn in its own lane hue, at least 0.92 saturated and no lighter than a set brightness per layer (`calm_beam.lum`: sheath, body, core; `calm_beam.sat`), and more solid (`calm_beam.strength` 0.85). Moving over rock or grass it changes colour and hardly brightness, and it is easier to see than the pale tube was. The struggle's two beams take the same colours while calm is on.

Inside, the rings and seams of the fighter's pattern give way to long streaks that run from the muzzle to the tip (short and slow at the hand, longer and faster further out), with a heart line on the core. Both take the layer's hue turned up to 30 degrees toward cyan and 0.05 brighter (`calm_beam.streak_up`): a change of hue far more than of brightness. No fighter's calm beam comes near a saturated red.

Ground dust born while the beam is calm (a shove, a landing, the beam's trail) is the ground's own shadow tone at no more than 0.3 alpha (`calm_hits.puff_a`): it was showing almost white after the beam.

What is left at the struggle's end is not an effect: with every effect hidden that stretch reads higher, so it is the camera moving the ground (ticks 920 to 932).

## The fire line's flames and embers (calm-deep)

With Reduce flashing on they are dull orange (`calm_hits.flame`, no brighter than 0.26) at `calm_hits.flame_a` 0.45 alpha. At full brightness a tongue of flame on dark rock, flickering and passing under the camera, read as a flash beside the lone beam.
