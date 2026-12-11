# carry-fx: effects go with a felled Pile-On body into its flight slot

VFX, 2026-12-11. Render only. Built on 841f5be2. Apply: `git apply docs/vfx/pending/carry-fx/apply.patch`.

## What it does

On cue `horde_carry` (docs/sim/fall-flight-api.md), before anything else reads the tick, every VFX effect that stores the old slot takes the new one:

| Stored by slot | On a carry |
| :--- | :--- |
| Entrance streak (`horde.gd`) | goes with the body (without this it ends at once, its place reading as away) |
| Energy marks and the smoke off a blasted body (`reach.gd`) | go with the body |
| Press marks (`press.gd`), a player's zip aimed at the body (`zip.gd`) | go with the body |
| The remembered owner of a shot or mine (`shots.gd`) | takes the new slot |

An effect still pointing at the destination slot belongs to an earlier flier, so it is dropped. Without that it would jump to the fresh body that refills the place. With the switch off the cue never comes.

## What play does today

- Enemies have no motion trails, after-images, aura or rocks from VFX. Those are the two players' only.
- Fall dust, speed lines and landing effects are laid at a point, or take the new slot from the later events.
- In a driven Pile-On (3 seeds, 7,200 ticks, 134 carries) the only VFX effect that ever stored an enemy's slot was the entrance streak, and no carry caught one still drawing.

So today nothing of VFX's would visibly cut off or double. The patch covers the stores that can hold an enemy slot, for when play reaches them.

## A hidden fault, fixed here

The position history behind the trail effects exists for the two players only. A trail effect on any other body read past the end of it, raised a script error and lost that frame's energy overlay. It is on main with five slots, whatever the switch says. Play doesn't reach it today, because the moves that make those effects only happen between players. Now such a trail is drawn from where the body is, with no length.

## Checks

- `effects_check`: 1367 ok, 0 fail, 0 script errors (10 new rows, section "horde: a felled body moves to a flight slot", with a real `SimHorde.carry` on nine slots).
- Control: with the move and the guard switched off, 5 of the 10 rows fail and the run logs 11 script errors.
- Every event and cue name VFX's code mentions (957), fed with slots up to 8 into a nine-slot match with every effect switched on: no script errors on the patched copy.
- No flash reading: with the switch off, no picture changes.

## Noted, not changed

- Encounter's wiring isn't on main yet. The checks and the probe stand in for it.
- `meteor.gd` `flat_out_of` takes the last other body in the list as the one it measures distance to. In a Pile-On that is a parked slot. The meteor burn is off by default.
