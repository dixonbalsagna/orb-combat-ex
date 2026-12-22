# ground-breaks: one object from the blow to the rest (off)

VFX, 21 December 2026. The design: docs/vfx/ground-breaks.md (stream 6 of docs/ep/proposals/planet-and-ground.md). **Behind `data/vfx/ground-breaks.json` `enabled`, false. Its check passes; it has not yet been judged in pictures, and nothing here has had a flash reading.**

## What it does

A crater throws slabs and lumps of the ground it was in, and the big and middle ones lie where they landed: the same objects, from one seeded list, so nothing is swapped, popped or faded. Read from the sim's crater records, never from events or the camera. Big pieces are the same on every quality level. Nothing lands in the fighters' band or toward the camera. A later crater takes the pieces lying where it digs. While it is on, the old crater chunks (earth.gd, blast.gd) stand down and their dust stays. Two extra draw calls a pane.

## Apply

`git apply docs/vfx/pending/ground-breaks/ground-breaks.patch`. It touches VFX's files, one entry in `tools/schemas/map.json` and five cases in `tools/fixtures/cases.json` (both Tools': a grant).

## Checks

`godot --headless --path . --script res://render/vfx/tools/ground_check.gd` passed: the same seed and record give the same pieces; a lighter level keeps the big ones exactly; nothing lands in the band or toward the camera; the flight ends exactly at the resting place; a real crater builds a set; the sim is not written. A settled frame of 3 sets took 105 microseconds on the development machine (one reading, not a budget). The data validator passed (0 errors).

## Not done

- Street markings on paving slabs, strata bands on rock slabs, the slide on a slope, beam trenches, slams with no record, water.
- Colours are first values per class; Rendering's ground colour at a point should replace them.
- A crater record has no heading, so the "away from the camera" side is taken from the line when the set is built. A player who joins after the line has turned would see the pieces round the other side. One spare number in the record would fix it (all 16 are used today).
- Flight and rest are drawn by this one view; Rendering has not been asked yet.
