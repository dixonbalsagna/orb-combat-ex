# The struggle's burst

A beam struggle that goes off (Combat's `beamStruggle.burst`, the cue `beam_end` with `source` "burst") is drawn by `render/vfx/burst.gd` and `burst_view.gd`; numbers in `data/vfx/burst.json`.

## What plays (60 ticks a second, the hit's frozen ticks counted)

| Ticks | What |
|---|---|
| 0 | the beams end and the core is there, at the point, at 45% of its size, in both lane colours (each on its own beam's side) |
| 0 to 8 | the core grows to its full size |
| 4 | earth clods and dust, or spray and foam on water, and (clash wave off) one flat ring; nothing high in the air |
| 8 to 15 | the core breaks into pieces that drift out and shrink; the light middle goes first |
| 9 or so | the hit's freeze ends: with the clash wave on, its one ground ring and dust dome (`clash_wave.gd`, `release_delay` 0) |
| 10 on | smoke, which clears as any smoke does |

## Size

The core is as wide as the shorter beam was long. It is never under four body heights (times `tier_k` for the higher tier of the two: 1, 1.25, 1.6, 2), never over 24, and on a close view the growth above four body heights stops at 0.7 of the screen's height.

## Rules it keeps

- Behind the fighters in depth. No light, no blend with the scene, no full-screen wash. Lane colours are never fire-red or white (`VfxAura.lane_color`).
- One ring: the sim's two rings of that tick are left out of the reference view (`VfxHub.reference_events`), the wave draws one and not two and the burst none; with the wave off (the default today) the burst draws the one ring.
- It asks the flash register as one explosion; refused, or under Reduce flashing or Reduced motion, the colours are darkened 10% and the light heart is lowered.
- Not handled: a second fight's struggle (`otherfights`, off by default) keeps the sim's rings and shows no core.
