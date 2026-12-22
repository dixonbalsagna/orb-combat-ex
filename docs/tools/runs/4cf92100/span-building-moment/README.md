# span-building-moment (Tools, 2026-12-21)

One file: `tools/flash/span_events.gd` (the RL-463 span reader), made to read the building moment the way Legal's RL-471 says.

## Why
The tool counted only `building_hit` (a body sent into a building) as the building moment. In Orb's state that event never happens (the planned BUILDING SMASH is air-braked 8 ticks after the plan; docs/tools/pending/friend-read-town-pattern/README.md, the finding sent to Encounter), so every span printed "building hit NOT SEEN", read "a finding", and would have waited for the 43,200-tick backstop. RL-471: a building damaged in stages and felled by a beam or a body counts for the building moment; body-into-building stays its own item.

## What changes
- The required moments are now: juggle, charge to full, beam, slam, **building damaged in stages** (`building_stage`), **building felled** (`building_fall`), crater (plus every arrived body kind having broken, as before).
- Body-into-building (`building_hit`) is its own printed line: "a body sent into a building (its own item, RL-471): first at tick N", or "NOT SEEN (a named finding, not a missing moment: ...)". It never makes the span incomplete or moves its end.
- The self-test names the new events and the changed sets (9 checks, 0 failed, run headless below normal priority, one lane).

## What the 3,000-frame run (50932340645) showed, for Legal and Rendering
Its flash reading was real, not a still match: **primary 2.5, area-15% 2.5, longer memory 2.5, red 0; the gate is 2.5; PASS, on the gate** (51 changes counted, 1152x648, 5,560 frames, reduced). The first, failed 20,000-frame run's 1.5 / 0 / 1.5 / 1.5 was a still match nobody played. The long run's result goes to Legal and Rendering with its span line; a reading over 2.5 there is a result, not a method failure.

## Checked
Godot self-test 9 checks, 0 failed (scratch tree, below normal priority); the patch applies on today's HEAD; content screen not changed (code only). After it lands, the 20,000-frame run is dispatched on that commit.
