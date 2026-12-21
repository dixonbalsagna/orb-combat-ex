# fallen-planet-point (Rendering, 2026-12-20): a fallen picture lies where it fell, through any turn, and flies on if taken away in the air

Orb's playtest item 15 ("fighters defeated by energy blasts stay stuck in midair"; Encounter's trace, docs/director/fallen-midair-2026-12-19.md), with Game Design's rulings-2026-12-20 section 2 and Encounter's juggle note. No switch: it changes what was a fault. Four files of mine; it applies after see-through and the host hooks (the same `pane_world.gd`, `look.gd`):

    git -c core.autocrlf=false apply docs/rendering/pending/fallen-planet-point/fallen-planet-point.patch

## The change

1. **Its planet point** (`render/core/pane_world.gd`).
   - **Before:** a fallen picture kept the line's x and the ground's height where it fell, so after a turn of the course it hung in the air (up to 2,359 units, Encounter's measure) or sank.
   - **Now:** it keeps the planet point it lies on, and each frame it's laid on the line as the line is now (WorldLanes.laid's mapping, the other way, on `S.frame`) and grounded there.
   - A picture outside the lanes' depth by more than `HORDE_FALLEN_BAND` (600) isn't drawn, and it's drawn again if a turn brings it back. Off a field world (no frame) the strip's own x and z are the place, as before.
2. **No straight drop.**
   - **A body taken away in the air** ("dropped" over its ground) flies on from its last speed, the host's last tick of the capture (`SimHost._fall_speed`, at most `HORDE_FALL_ARC_MAX`, 6,000 a second; none across a park), at the sim's drop gravity, in the frame it fell in, until it meets the ground. It lies there from then on.
   - **A body that landed** ("sent", or "dropped" on the ground) lies where it landed from the first frame, with no drop.
   - The juggle's bodies end the same way, with no new slot.
3. **The host** (`render/core/sim_host.gd`): the fall's list carries that speed (`[..., how, vx, vy, vz]`).

## Checked (HEAD, World's heap records, Netcode's grant, the rubble colour, the crater bands, see-through and the host hooks; main's data and Orb's state)

- **`horde_draw_check`'s new rows** (7; a fall laid into the host's list, 150 over the ground going 600 a second, drawn by the pane's own rule on the row's clock), passing in both states. The check: 0 of 72,898 failed (main's data), 0 of 107,829 (Orb's state).
  - **The arc:** a quarter of a second after the fall it is 150 along the line and still over the ground (48, or 243 in Orb's state, over the ground under it), not straight down.
  - **The landing:** it lies on the ground where it met it.
  - **The turn:** through a 90-degree turn of the course (the real frames), it's drawn 0.00 units from its planet point and 0.0 over the ground there. That's 417 units (3,361 in Orb's state) along the line from where it lay before, so it keeps the place, not the line's x.
- **Render gates** depth, open, pane, flash_reg, after, stage, hud_words, crater_still, fore_line, ground and tile: pass in both states, except Orb's `crater_still` edges row at 14.44, the same as main's (item 4). 0 script errors. CI's data job: 41 of 41.
- **Flash, both modes:** PASS at 1024×768, scale 1 and 2 (2 / 0 / 2, 0 of 4). That's Pile-On through a 60-degree turn at tick 150, 400 frames.
- **Look** (scratch stills, Pile-On through the turn, with everything else alike):
  - A body felled in the air moves on along the line as it falls (frames at ticks 300 and 325), where before it dropped straight.
  - After the turn, a picture that before stayed at its old line x lies at its own place.
