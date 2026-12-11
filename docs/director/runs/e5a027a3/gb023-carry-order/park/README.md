# GB-023: a refused carry is tried again after the tick's landings

Encounter, 2026-12-11. Built on main e5a027a37; applies to cff99880b. Records: `docs/director/runs/e5a027a3/gb023-carry-order/`.

**The bug** (QA's re-read, `qa/known-bugs.md` GB-023): with flight on, 15 of 788 refused carries held their place because a flier landed later in the same tick, after the carry was tried.

**Why:**
- A seat's blow lands, and the body falls and tries its carry, in `DirHorde.tick`'s main loop.
- That loop walks the slots in order: the seats first, the flight slots last.
- A flier that lands that tick is parked when the loop reaches its slot, after the fall's carry has already found both slots busy.

**The brief (the EP):** try the carry after the tick's landings, or retry once after them, so a slot freed that tick is used. Add a horde_check row and a negative control, with the golden unchanged with flight off.

## The change (`gb023-carry-order.patch`, Encounter's own files, sha1 248c5fce4be175d9332292f64fd344b014723787)

`sim/director/horde.gd`:
- **At the fall** (`_fell`), with flight on: a carry refused because both of the seat's slots are busy is noted (the place, the felling seat, the body).
- **After the main loop** (`_carryRetry`, the last thing in `DirHorde.tick`): each noted carry is tried once more, so a slot a flier freed that tick is taken. If the body is still in its place and a slot is free, it's carried and its place refills 2 ticks later, as at the fall; if not, it keeps its place until it lands, as ruled.
- **A shot's fall needs no retry:** `DirHorde.shots` runs after the tick, when every landing of that tick is already parked, so its carry sees the tick's final slots.
- **The note lives for one tick only.** It's cleared at the start of every `DirHorde.tick`, so a carry is never retried in another tick or another state, including a rollback's re-run.
- **With flight off** (main), the carry isn't tried at all, as before (it returned -1 there). Nothing changes, and the golden is byte-equal.
- **`noCarryRetryForTests`** (tests only): the carry tried once at the fall, as before, for the negative control.

`sim/director/tools/horde_check.gd`, **T22**, 4 rows, with `hordeFlight`:
- **staged:** three heavies from seat 0 at once; the third finds both slots busy and is noted. A flier lands (parked as the main loop parks it), and the retry carries the third into the freed slot, its place refilling in 2;
- **the staged negative control:** the third keeps its place;
- **seeded,** an X X B pad from wave 3 on seeds 48 and 45 (9,000 ticks each): 0 falls kept their place while their seat had a free flight slot at the tick's end; 82 kept it with both slots busy, as ruled; 135 carried;
- **the seeded negative control:** 3 such falls.
  - A scratch sweep of seeds 41 to 60 found 9 such falls in about 800 refused carries; QA read 15 in 788. Seeds 48 and 45 were picked from it.

## Checks

On main e5a027a37 plus the patch (records: `gates.txt`):
- **The golden doesn't move** (flight off): regenerated, it's byte-equal to main's. Parity: golden check passed.
- Validate: 0 errors. Determinism lint ok. Ratchet 334.
- **horde_check: 267 of 267** (T22's 4 among them).
- **Simulation's fall_flight_check: 0 failed**, and its negative control passes. Its drive turns the carry off with `noCarryForTests`, so it never notes a retry.
- These all pass: horde_gates runs 0 to 12, horde_build_check, horde_body_check and horde_lone_check.

## Limits

- **The retry is once, after the main loop.** A fall later in the tick than the loop (a shot's) sees the tick's final slots already, so it needs none.
