# GB-019: the refill at the fall (Encounter's wiring of Simulation's flight slots)

Encounter, 2026-12-11. Built on main 841f5be26 plus the roof park, which has since landed (9a4607327, b5f085a28). **Both patches apply to main 56cf49b98.** There, Simulation's fall_flight_check, with its new same-tick row 6, passes with the grant, and horde_check passes 258 of 258. Records: `docs/director/runs/841f5be2/gb019-flight/`.

**The ruling** (Game Design, `docs/design/rulings-2026-12-11.md` §2, GB-019):
- at the fall, the felled body stops being one of the three places, and its place refills 2 ticks later;
- its flight goes on unchanged: the same path, roof send, crater and landing;
- each seat has up to 2 bodies in flight outside the places, and with both busy the next felled body keeps its place until it lands, as today.

**Simulation's part has landed** (63e7e4eab: flight slots past the five places, `SimHorde.carry`, `horde.json` `flight`, off; `docs/sim/fall-flight-api.md`). This park is Encounter's wiring, its four points.

## The change (`gb019-flight.patch`, Encounter's own files, sha1 69efbc7b9f0416b5bbe34a0cc5586c28bf1912a5)

`sim/director/horde.gd`:
1. **The carry at the fall** (`_fell`): after a medium's 1 bh send or a heavy's launch by a seat, `SimHorde.carry` moves the body to that seat's free flight slot. When it does, the place gets `hd.t = now + respawn.ticks` (2), so it refills while the body flies on.
   - With both of the seat's slots busy, carry refuses and the body keeps its place, as today.
   - A light's drop carries nothing.
   - A charged shot's 1 bh send is a medium send and is carried. A shot from a seat that has left (no felling seat) isn't.
   - A roof send is a heavy fall, so it's carried too.
2. **A landed flier parks with nothing to refill** (`_away`): in a flight slot, `hd.t` stays 0. The slot is free again, and the existing landing branch of `DirHorde.tick` (a sent body no longer launched and with no rush) does the rest.
3. **The walks over the places stop at `SimHorde.placeEnd()`.** Ten loops:
   - the refill (`_run`), and the next arrival's seat (`_markFor`);
   - the lunge's pick, the stick's cone (two loops), the nearest body, the string's step, the nearest pack body;
   - the wind-ups spoiled when a seat leaves or goes down.
   Two keep walking every slot, so a flier gets exactly what a sent body in its place gets today: the main loop of `DirHorde.tick` (its landing) and `_marks`.
4. **Counting (Encounter's call): a flier counts toward no seat's pack.**
   - `_markFor` no longer sees it, so arrivals refill around the player who felled it, as the ruling means ("the field must not empty because a player used it").
   - `R.up` already counts a body out at its fall.
- `noCarryForTests` (tests only): a sent body stays in its place, for Simulation's check, which drives the carry itself.

**The switch stays off** (`horde.json` `flight.enabled`). With it on, a Pile-On has 9 fighter slots and sends `horde_carry`. The views must hand a body's picture to its new slot first: Rendering, Camera (its `split_rig` loops over the places), Animation, UI, Audio and VFX, per Simulation's API note. When to turn it on is the EP's call.

`sim/director/tools/horde_check.gd`: **T20**, 8 rows, with the setup's `hordeFlight` (`_stage` gains an optional setup):
- **a heavy:** the felled body is in seat 0's flight slot 5, still sent and flying, and `horde_carry` is said. Its place refills at the fall plus 2 and is back in the fight 2 ticks after the fall, while the flier flies on (it lands at 125). The landed slot parks with nothing to refill;
- **a medium and a light:** a medium's send is carried; a light's drop carries nothing, and the body is away at once;
- **two a seat:** three heavies at once take seat 0's two slots and the third flies on in its place; seat 1's slots stay free;
- **counting:** two players, one body marking seat 0, felled and carried. The next arrival goes to seat 0. With flight off, the sent body is still counted for seat 0 and the arrival goes to seat 1;
- **off:** five slots, and a heavy's body flies on in its place, as before;
- **seeded, an X X B pad from wave 3:** places in the fight average 1.31 a tick with it on against 1.07 off; 21 carried, at most 2 flying at once.

## Grant (Simulation)

`grant-simulation-fall-flight-check.patch`, sha1 67b4637a6b0bc9671901a18b83f701986568a8b6, in `sim/core/tools/fall_flight_check.gd`:
- **one line:** `DirHorde.noCarryForTests = true`. The check drives `SimHorde.carry` itself, standing in for this wiring. Without the line, `_fell` carries first and 8 rows fail (`gates.txt`: the check unpatched against this park);
- **row 4's landing:** the row spotted a landed flight slot by `hd.t > 0`, which is how the slot looked without this wiring. With it, `_away` parks a landed slot with `hd.t` 0, so the row now spots a slot that was flying and is now away, and checks it's parked with nothing to refill.

With the grant, the check passes 0 failed, and so does its negative control.

## Checks

On main 841f5be26 plus the roof park, Tools' roof-required, this patch and the grant (records: `gates.txt`):
- **The golden doesn't move:** regenerated, it's byte-equal to main's (the switch is off). Parity: golden check passed.
- Validate: 0 errors. Determinism lint ok. Ratchet 334, as main.
- **horde_check: 258 of 258** (T20's 8 among them).
- **Simulation's fall_flight_check:** 0 failed with the grant, and its negative control passes. Unpatched against this park, 8 rows fail, which shows the grant is needed.
- **On main 56cf49b98** (the roof park landed, the views' carry work in, Simulation's row 6) with this patch and the grant: fall_flight_check 0 failed, its negative control passes, horde_check 258 of 258.
- These all pass:
  - horde_gates runs 0 to 12, and its jump row with its negative control;
  - horde_build_check, horde_body_check and horde_lone_check;
  - Audio's horde_sound_check;
  - Controls' horde_refusals_test and target_tap_test.

## The read (not QA's re-read)

QA's pileon_read pads (a copy, read only, with `--flight` setting the setup's `hordeFlight`), on Orb's build data as QA's run.sh applies it. Medium; 6 seeds alone, 4 with two; flight off against on (`reading.txt`).

| | Time | Body lost | Two in the fight (% of a wave) | None in reach | Pack blows landing |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Mixed alone, off | 8:00 | 33% (30 to 41) | 58% (worst wave 34%) | 12% | 953 |
| **Mixed alone, on** | 7:47 | **45%** (43 to 49) | **94%** (worst wave 82%) | 1% | 1,299 |
| Mixed with two, off | 8:03 | 11% | 32% (worst wave 12%) | 29% | 372 |
| **Mixed with two, on** | **6:27** (6:17 to 6:31) | 28% | **91%** (worst wave 81%) | 1% | 1,017 |
| Mash alone, off and on | 5:17 | 42% | 95% | 1% | 1,413 (identical: a light carries nothing) |

- **The field no longer empties:**
  - two bodies are in the fight for 94% of a wave alone, against 58%; QA's reading 21 asks for 60% or more;
  - with two players, 91% against 32%;
  - nobody in reach falls from 12% to 1% alone, and from 29% to 1% with two.
- **The mixed pad's loss rises to about 45%** (3 of 6 seeds above it: 46, 47 and 49). That's Game Design's trigger for GB-021: "if the mixed pad passes 45% after GB-019 and GB-020 land, the lever is Medium's lane gap, `gapTicks` 113 to 125". It's for QA's re-read and Game Design to call.
- **With two players, runs end at 6:27,** against 8:03, inside target 5's 6 to 8 minutes (the shortest seed 6:17).

## Limits

- **The switch is off on main,** so nothing a player sees changes until the views are ready and the EP turns it on.
- **One fall path isn't carried:** a shot from a seat that has left (no felling seat) keeps its place, as today.
