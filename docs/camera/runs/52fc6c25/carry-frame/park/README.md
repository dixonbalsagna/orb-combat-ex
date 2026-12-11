# Parked: the camera follows a carried Pile-On body (carry-frame)

Camera, 2026-12-11. The EP's brief: with Simulation's flight slots on (`docs/sim/fall-flight-api.md`, `data/fight/horde.json` `flight.enabled`, off on main), Pile-On has 9 slots, and a felled body moves to a flight slot (5 to 8) on cue `horde_carry`. The camera must follow it with no picture jump, a carried focus must hand over or be released as a knock-out as pile-on-calm does now, and place loops must stop at `SimHorde.placeEnd()`.

**Apply on main** (cut on 52fc6c252): `git -c core.autocrlf=false apply carry-frame.patch` (sha1 0528405ade6a834fc2e1d5a52833335680434578, 5 files, all mine):
- `render/camera/split_rig.gd`: the handover, and per-slot state for 9 slots.
- `render/camera/tests/pile_calm_check.gd`: the idle and carry rows, plus `--flight`, `--carry` and `--negative-control`.
- `render/camera/tests/horde_view_read.gd` and `target_frame_check.gd`: the pads' place loops stop at `placeEnd()`.
- `docs/camera/pile-on-camera.md`: a short carry-frame section.

No grant is needed. Nothing changes with the flight switch off.

## The change

**The handover (`_carry_read`, first thing in the rig's tick):**
- The sim has already swapped the two slots (`SimHorde._swap`) before the camera's tick.
- On each `horde_carry` cue, the rig swaps its own state for those two slots the same way:
  - each body's framing weights (the one view's and each pane's);
  - its wind-up flag and its target-frame hold;
  - every slot number the rig holds: the focus and candidate, the partner, the held target and pick, and the shots' bodies (`_CF_INTS`, `_CF_PAIRS`).
- The flier is then framed exactly as a launched pack body flying on in its place.
- **A carried focus is released as a knock-out.** A body in flight isn't in the fight (`_poc_focus_tick`), so the 0.5 s still gap follows, on the same tick as without the carry.
- The place that refills is a new body and eases in from no weight, as today.
- With no cue, nothing happens.

**Nine slots:**
- The per-slot arrays grow to the match's slot count in `_roster` (5 with the switch off, so nothing changes).
- The pane loops that were hard-coded to 5 now read the array length.
- `_pair_mid`, the one slot-count average, counts the places only when the flight switch is on. It counts a carried body in the place it left while that place waits, so a free flight slot doesn't weigh the middle toward the player.

**Place loops:**
- The rig has no place loops. Its loops frame bodies, not places, so they walk the flight slots too.
- If a flier were left out of them, it would drop out of the framing set at once on its carry tick: the jump the brief rules out.
- The test pads' place loops (which body to fight, wind-ups at you) stop at `SimHorde.placeEnd()`.

## Proof (`results.txt`)

**`pile_calm_check`, flight switch off (CI's run): 41 passed.** That is the 31 rows as before, plus:
- **idle:** with flight slots made and nothing carried, the picture is identical to none, every tick for 1200 ticks.
- **carry:** 8 carries. Each is the same match run twice, one carrying the n-th felled body and one leaving it in place, with refills held in both (as `fall_flight_check` row 3).
  - The picture is identical every tick, from the start to 300 ticks past the carry, while the matches are the same with the slots swapped back.
  - That covers calm on and off, a second fall, three seeds, and two players. 3 of the 8 carried bodies were the focus.
  - In the two-player pair the matches part 43 ticks after the landing. That's Simulation's slot order at a landing (`fall_flight_check`'s note), not the camera, so the row asks for the matches to stay the same through the landing.

**`pile_calm_check --flight`: 32 passed.**
- The flight slots are on, and Encounter's wiring is stood in for after each step: each felled place is carried to its seat's flight slot, the place refills after `respawn.ticks`, and a landed flight slot refills nothing. 104 bodies were carried over the runs.
- Every pass line holds with the bodies refilling. The calm camera read: drift 6 turns a minute (34.5 with the switch off), still 27.4% (11.4% off). Line 7 (target in the picture) was 96.1%, against 99.2% without carries; the line is 95%.

**`--negative-control`:** with the rig's handover undone at each carry, 3 of 8 carries jump the picture by about 13 units on the carry tick: the switch-off rig and both two-player pairs.
- Under the one-player calm camera the flier isn't in the picture's set (only the focus and wind-ups are), so its weight going with it doesn't show there.
- The focus row would catch a wrong focus.

**`target_frame_check`: 36 passed.**

## For Encounter's wiring

- The stand-in carries after `SimCore.step`, using the seat a place's mark points at.
- Encounter's real call goes inside `DirHorde._fell`, so the cue comes in the same tick's events. The rig reads it the same way either way.
- One thing the camera depends on: `horde_carry`'s `text` is the place's slot number, as the API says.

## Traps

- A runtime error in a `--script` run doesn't end the run: the launcher stops parse errors only. One of my runs hung that way, and I stopped it by its PIDs.
- `pile_calm_check`'s own `wind_was` is now grown to the rig's slot count.
