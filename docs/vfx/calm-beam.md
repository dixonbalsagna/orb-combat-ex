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

The lone beam still read over at ticks 361 to 448. Tools' reader and a change map showed why: the beam's end goes down only once; the extra flashes come from the camera sliding a light tube over dark ground while the beam holds. So a calm beam is drawn in its own lane hue, at least 0.92 saturated and no lighter than a set brightness per layer (`calm_beam.lum`: sheath, body, core; `calm_beam.sat`), and more solid (`calm_beam.strength`, 0.85 then; 0.7 now, see the flames below). Moving over rock or grass it changes colour and hardly brightness, and it is easier to see than the pale tube was. The struggle's two beams take the same colours while calm is on.

Inside, the rings and seams of the fighter's pattern give way to long streaks that run from the muzzle to the tip (short and slow at the hand, longer and faster further out), with a heart line on the core. Both take the layer's hue turned up to 30 degrees toward cyan and 0.05 brighter (`calm_beam.streak_up`): a change of hue far more than of brightness. No fighter's calm beam comes near a saturated red.

Ground dust born while the beam is calm (a shove, a landing, the beam's trail) is the ground's own shadow tone at no more than 0.3 alpha (`calm_hits.puff_a`): it was showing almost white after the beam.

What is left at the struggle's end is not an effect: with every effect hidden that stretch reads higher, so it is the camera moving the ground (ticks 920 to 932).

## The fire line's flames and embers (calm-deep)

With Reduce flashing on they are dull orange (`calm_hits.flame`, no brighter than 0.26) at `calm_hits.flame_a` 0.45 alpha. At full brightness a tongue of flame on dark rock, flickering and passing under the camera, read as a flash beside the lone beam.

## The marks that say a blow landed (RL-529, calm-marks2)

Flying dark chips over striped ground were the whole of a plain brawl's reading. A see-through tone could not be both seen on a dark facet and gentle on a light one, so the marks have no colour of their own: `render/vfx/shaders/blow_dust.gdshader` draws each pixel as **what is behind it, darker by `blow_marks.dim` (0.07 of relative luminance, about 0.06 as measured), never more than half, and a little greyer** (so it shows on sand too). Ground too dark for that is lightened by the same step. A change under 0.10 does not count as a flash, and pieces do not add up where they cross, since all of them read the same frame.

**The knock (every blow, blocked ones too).** The struck body is drawn pushed away from the blow by 6% of its height (a medium 7%, a heavy 10%; a launched body flies anyway) with a slight lean, out in two ticks and home by the ninth; half as far with Reduced motion. Drawing only: the sim never moves. Feet, shadow and aura go with the body. Animation's own flinch (the reaction pose and the shiver) stays as it is underneath; it bends the body but does not move it.

**The star (at the point of contact).** A hard-edged star in the striker's own tone (Grist sky blue, six points; Loupe a pale violet, five; others amber, seven), over the two bodies. It is mostly a change of colour: each pixel keeps the brightness of what is behind it, moved by at most 0.07, one way for the whole burst (`render/vfx/shaders/blow_star.gdshader`). Saturated red behind it (a red shirt) is left exactly as it is, so the star has a gap there; no tone or blend of ours reaches red 0.75; never more than 0.19 from what is behind it in u'v'. Nine ticks (two to open, four held, three to close), at most one on a spot in 15 ticks and two up at once, so blows in between show the knock alone. At most 25 x 25 pixels on a 640 x 360 screen. The struck body's outline takes the striker's deep tone (no brighter than 0.08) while the knock lasts. All numbers: `data/vfx/energy.json`, `blow_marks` (`star_*`, `tones`, `points`, `deep_lum`). **Its place:** at its first drawing it is put on the striking fist, foot, knee, elbow or head as drawn (`FighterView.strike_at`, `VfxBlowMarks.place`), once; no further in than `star_edge` from the struck body's middle, and a limb more than `star_reach` before him (a shot, a blow not there yet) leaves it at his near side. It is drawn at the fist's own depth with only its depth test brought `star_front` nearer: moved nearer itself, it slid down the picture to the hips.

A blow is read by where its dust is, its size and its shape (`render/vfx/blow_marks.gd`):

- one soft puff at the far side of the struck body, along the blow; a heavy's twice a light's. Behind the body, never at the fist. One puff per place every two thirds of a second at most (1.5 a second), three in view; each rises and goes once;
- `step` 2: small pieces lying on the ground under the struck body;
- `step` 3: three or four slow flying pieces for a heavy or a launch.

**Cost:** the shader reads the screen, so the Compatibility renderer copies the frame once on the ticks where a mark is up (the node is hidden otherwise), and one more draw call. The struggle's distortion already does the same.
