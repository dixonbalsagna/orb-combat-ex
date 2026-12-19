# roof-send-row (Animation, 2026-12-18)

Test-only, one file (`render/anim/tools/anim_check.gd`). Encounter's note (`docs/director/plain-fight-roof-send-2026-12-18.md`): the `horde poses` row "a launched pack body sent over a roof" never got a roof send on its seeds; it read whatever ordinary send turned the head high.

## What it does now

- The fall it reads is staged over a house: the seat is put four body heights above the nearest house a roof send could go into (`_hz_over_house`), so the planner offers the send.
- It accepts only a send the planner picked as ROOF SMASH (`DirHorde.roofWhyForTests` and `roofWhyLog`), trying seeds until one does (try 1 here).
- What it asks of that send changed with what a roof send does: the body does not come down on the ground, the house takes it mid-flight (51 ticks). So the old "down on landing" is replaced by: the pose stays limp (its own head no higher than 16; 7.3 read), the arc turns it (the drawn head up to 81), at least 28 ticks in the fallen phase, and the house takes the body. The 120-tick window stays.

## Checked

`horde poses` in main's data and in Orb's state: 0 failed. The whole push set: 0 failed in main's data and in Orb's state. No picture changes.
