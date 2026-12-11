# gb020-flurry: a grunt takes half from a same-seat light inside 12 ticks (GB-020's speed half)

Encounter, 2026-12-11. Built on main cff99880b plus GB-023, then **re-cut on main 53aec029f** (GB-023 landed as dfa5b22ea). The flurry's integers now sit on their own indices, at Simulation's word. **All three patches apply to main 0d11afa38.** Re-cut records: `gates-recut.txt`. Records: `docs/director/runs/cff99880/gb020-flurry/`.

**The ruling** (Game Design, `docs/design/rulings-2026-12-11.md` §7):
- A light (or a bolt) on a bruiser or a speedster within 12 ticks of the same seat's last light on that body counts 0.5. The first light of a flurry counts whole.
- Fodder are unchanged, and the other seat's lights never count.
- The blow's cue says "half"; the picture (a lighter hit) is VFX's, Audio's and Animation's.
- Hard rows, all 0:
  - a fodder light counted half;
  - a half more than 12 ticks after the same seat's last light;
  - a half caused by the other seat's light.
- Report the masher's run time and downs with flight on against the mixed pad. The EP's stop conditions: the masher goes down at Medium, or ends slower than the mixed pad and loses more than 60% (Game Design's two-thirds fallback).

## The parts

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `gb020-flurry.patch` | Encounter | `sim/director/horde.gd` (`_flurry`, in `_land` and `shots`), `sim/director/tools/horde_check.gd` (T23, 9 rows, and T14's step test, below) | fa8398598981c2dc11000951fc0e61a73f15a801 |
| `grant-simulation-horde-flurry.patch` | **Simulation (a grant: `data/fight/horde.json`)** | `blow.flurry` {`enabled` true, `windowTicks` 12, `worth` 0.5, `fodder` false} beside `blow.shot`, and its note | 8b5f40069545288488b16593b0b60cfd677937f9 |
| `grant-tools-horde-flurry.patch` | **Tools (a grant)** | `tools/schemas/fight-horde.schema.json` (`blow.flurry`, required, closed), `tools/fixtures/cases.json` (two bent cases), `tools/fixtures/virtual/data/fight/horde.json` | c0ed1119a85d385a37f31beaf1f50fb47480b227 |

**Audio:** `horde_blow` gets a new text, "half". Audio's `horde_blow` rules list each text and have no wildcard, so its horde_sound_check fails on a text its data doesn't know. **Audio's entry must land with this** (its duller hit, or a named silence until then). My gates used a named silence in a scratch copy only.

## What it does

- **`DirHorde._flurry(S, A, M)`** returns a light's share: 1, or `flurry.worth`.
  - Each pack body keeps each seat's last light on it as its own integers (`F_L0` + the seat: the live tick plus 1), and a refill is a fresh body with none.
  - **They sit on their own indices** (Simulation's ruling): `F_L0` is 14, past every seat integer (`T_RN`, the roof's last). Seat 0 uses 14 and seat 1 uses 15.
    - A touched pack body's block is sized to `F_N` (16) by its own setter, `_fs`; a seat's block keeps its sizes.
    - So no read of a seat's integers on any fighter can meet a flurry tick: `hasTarget`'s `T_ON`, `_blowBody`'s `T_BLOW`, the views' loops over all bodies.
  - A light counts `worth` when it lands within `windowTicks` of the same seat's last light on that body. Every light restarts the window.
  - Fodder count whole unless `flurry.fodder` (Game Design's next lever, off). A shot with no felling seat counts whole.
- **The player's blow (`_land`):** a light takes `worth.light × share`.
- **Shots (`shots`):** a shot that counts as a light (a bolt, an arc, a shard, a lob, a mine) takes `shot.light × share`; a charged shot is never a flurry.
- **The cue:** `horde_blow` "half" (actor the seat, source the body's keys) on each half. The hit's damage, its reel and the shrug are unchanged; only toughness counts the half.
- **Off** (`flurry.enabled` false): every light whole, as before.

## The rows (horde_check T23, 9 rows, all pass)

- **A bruiser,** lights at 0, +10, +25, +30: 1, 0.5, 1, 0.5, with 2 halves said.
- **A speedster,** at 0, +12, +13: 1, 0.5, 1 (12 is inside the window, 13 past it).
- **A fodder,** at 0, +5, +5: all whole.
- **Apart from a seat's integers:** after a flurry, the bruiser's seat integers (0 to 13) are all 0 and `hasTarget` is false. Its flurry integers sit at 14 and 15, in a block of 16.
- **Two seats:** seat 0's light, seat 1's 5 ticks later, then seat 0's 10 after its own: 1, 1, 0.5.
- **A bolt** 6 ticks after a light counts 0.5. A fresh body in the same place, hit 3 ticks later, counts whole.
- **Off:** lights 4 ticks apart all whole.
- **Seeded, one masher** (X every 8, from wave 3): 221 of 500 lights half. Hard rows: fodder half 0, half past 12 ticks 0, half from the other seat 0, and no half missed.
- **Seeded, two seats** each pressing X every 15 ticks, 7 apart: 518 lights. Hard rows all 0. The 53 halves are each the seat's own second light inside the window: a kept press thrown right after a lunge.

## The read (`reading.txt`)

QA's pileon_read pads (a copy, read only, with `--flight` and `--noflurry` in memory), on Orb's build data as QA's run.sh applies it. Medium, flight on, 6 seeds alone, flurry off against on.

| Pad | Flurry off: time, body lost, downs | **Flurry on** | Halves said |
| :--- | :--- | :--- | :--- |
| **Masher** (X 6 a second, never defends) | 5:18, 41.9% (40 to 44), 0 | **6:26, 56.6% (54 to 58), 0** | 4,432 |
| **Mixed** (the target reader) | 7:47, 45.6% (43 to 49), 0 | **7:51, 47.3% (43 to 51), 0** | 244 |
| Light-only medium pad | 8:31, 57.0% (52 to 63), 0 | 9:01, 63.5% (61 to 66), 0; every wave cleared | 699 |

- **Target 3 is in, on both halves** (masher against mixed, flight on):
  - the masher loses more, 56.6% against 47.3%;
  - it clears **18.0% faster** (6:26 against 7:51), within 20%. Without the flurry it was 31.9% faster.
- **The EP's stop conditions don't hit:** the masher never goes down at Medium, and it ends faster than the mixed pad, losing 56.6% (not over 60%). No two-thirds fallback.
- **The light-only pad** still clears every wave with no down (Game Design's bound), losing 63.5%.
- **The mixed pad's mean loss** is 45.6% with the flurry off and 47.3% on: over 45% both ways. That's Game Design's GB-021 trigger ("QA's next read with flight on puts the mixed pad's mean alone over 45%"). It's for QA's read and Game Design to call.
- **Halves for the mixed and light-only pads:** reported, not 0 (244 and 699 over six runs; QA expected 0). Their presses are 15 ticks apart, but a lunge's flight can land a light inside 12 ticks of the last.

## Checks

On main cff99880b plus GB-023, these three patches and a scratch Audio entry (records: `gates.txt`):
- **The golden doesn't move:** regenerated, it's byte-equal to main's. Parity: golden check passed.
- Validate: 0 errors. Its self-test passes 10,554 of 10,554, with the two bent cases refused. Determinism lint ok. Ratchet 334.
- **horde_check: 275 of 275** on the first cut (T23's 8 among them); **276 of 276 on the re-cut** (T23's 9).
- These all pass:
  - horde_gates runs 0 to 12, and its jump row;
  - Simulation's fall_flight_check;
  - horde_build_check, horde_body_check and horde_lone_check;
  - Controls' horde_refusals_test and target_tap_test.
- **Audio's horde_sound_check passes 0 failed** with Audio's one-line fix (landed since, 0e3fb84c7) and the scratch `horde_blow` "half" entry.
- **T14's step test, a check gap this exposed:**
  - On the first pass, one T14 run met a press made on the very tick its blow's body fell. That press is the kept press, thrown at once as the 1.5 bh step with "fall", by the rule. The check wanted the kept press from before the step.
  - The test now also counts a press made that tick (horde_check is mine). T14 passes, and its control still finds 134 unexplained changes.
  - The flurry's timings produced the case; it isn't a game fault.

## Limits

- **The re-cut changes no play:** the seeded rows read the same as the first cut (221 of 500 halves; 53 for two seats).

- **The picture isn't here:** the lighter hit is VFX's, Audio's and Animation's, and the look gate and both flash modes come before any Orb build. Until then a half hit looks like any light.
- **One seed set,** 6 seeds alone. QA's re-read is the formal one.
