# fold-lean: the fold leans down over the town (Game Design's §8 b), and the roof offer asks inside World's box

Encounter, 2026-12-11. Built on main c024d342e (World's roof-cap, committed locally) plus `docs/director/pending/roof-cap-caller/`. Roof-cap-caller has since landed (b555d175d), as has Audio's staging fix (668686d11). **All three patches apply to main 668686d11,** with files identical to the tree I tested. Records: `docs/director/runs/c024d342/fold-lean/`.

**The ruling** (`docs/design/rulings-2026-12-11.md` §8 b; the EP's brief):
- While a seat has a house in roof reach and its chest is more than 6 bh above that house's roof, the fold's places sit level with the chest or up to 2 bh below it, never above.
- They never sit lower than 3 bh above a roof. The third place stays free, startUpBh is untouched, and the player is never moved.
- Hard rows, 0:
  - a fold place set above the chest while the lean is on;
  - a fold place set below 3 bh over a roof.
- The roof offer's sender for World's box (`roofCandidates(S, D, A)`) is roof-cap-caller's, one park earlier.

## The parts

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `fold-lean.patch` | Encounter | `sim/director/horde.gd` (the lean), `sim/director/tools/horde_check.gd` (T24, 6 rows; T18 and T21 read the new integer and the box) | 242ba341183204b50b50d8283ca0c75230d64db6 |
| `grant-simulation-fold-lean.patch` | **Simulation (a grant: `data/fight/horde.json`)** | `roof.fold` gains `leanAboveBh` 6, `leanDownBh` 2 and `floorBh` 3, with its note | f053f1acbb7c84d7b62d3db108f9f9b1d90ce956 |
| `grant-tools-fold-lean.patch` | **Tools (a grant)** | `tools/schemas/fight-horde.schema.json` (the fold's three keys, required), `tools/fixtures/cases.json` (one bent case), `tools/fixtures/virtual/data/fight/horde.json` | 28e94af4bcac7b4e6fd536aa6167668c58d6f656 |

## What it does (only with World's roof switch on)

- **The fold's read** (`_roofRead`, every `fold.everyTicks`): each seat keeps its nearest house in roof reach.
  - It's stored as the house's building index plus 1, signed by its side (`T_RNEAR`, which was `T_RSIDE`, the side alone). No new integer: the fold reads the sign, and the lean reads the house's roof as it stands now.
  - It asks `roofCandidates` from the seat **without a sender**, so World's box doesn't hide a town deep below: that's the town the lean is there to come down to.
- **The lean** (`_leanRoof`, `_circleY`): while the seat's chest (`SimShots.chest` over its feet) is more than `leanAboveBh` above that roof, a folded place circling the seat sets its height (its feet) from level with the seat down to `leanDownBh` below it, on the circle's phase.
  - It's never above the seat (its chest never above the seat's chest), and never lower than `floorBh` over the roof.
  - Otherwise the circle is as it was, `crowdY` above and below.
  - The third place and arrivals are unchanged, and the seats are never moved. Only where a folded place steers changes.

## The rows (horde_check T24, 6 rows, all pass)

- **High:** a seat 16 bh over the start town (its nearest roof 9.9 bh below its chest) sets its folded places from level with it down to 2 bh below, never above.
- **The third place** keeps its circle, 2 bh above and below.
- **Low:** over the same house, its chest 5 bh over the roof (under the 6 bh line): no lean, and the folded places circle as before. The row sets the seat by the roof, not the ground: on main's start town, ground 4 bh up can still sit 9 bh over a lower house's roof.
- **The floor:** with the lean asked of a seat 4 bh over the roof, its folded places sit from 3 to 4 bh over the roof, never under 3.
- **Off:** with World's switch off, the circle is as it was.
- **Seeded hard rows** (pack landing on, seed 33, 5,400 ticks): 647 folded places set while the lean was on (2,375 ticks of it).
  - Set above the seat's chest: 0. Set under 3 bh over the roof: 0.
  - They sat 0.81 bh below the seat on average, 581 of them within 1 bh of where they were set.

**T18 and T21 on World's box:**
- T18 compares the fold's side as the sign of the new integer.
- T21's bounds row tallies its houses over the seeded run too: with the box, the staged sweep ends at its first house. Every house the allowance let in was inside 600 and 45° (17 of 17), and 72 past a bound were turned away.

## The read (`summary.txt`)

The game's own Pile-On setup, the mixed pad, whole runs; roof, World's box and pack landing on; §6's row allowance on; 6 seeds alone, 4 with two; the lean on against off.

| Pack landing on, the box, §6's allowance on | **Lean on**, alone | Lean off, alone | **Lean on**, with two | Lean off, with two |
| :--- | :--- | :--- | :--- | :--- |
| **Heavy falls with a house inside the box** (Game Design's "could") | **61%** (460 of 755) | 23% (173 of 763) | **69%** (602 of 868) | 20% (164 of 841) |
| **Roof sends** | **81** | 42 | **63** | 39 |
| The band (roof sends of those falls) | 18% | 24% | 10% | 24% |
| First 30 s | 31% | 37% | 30% | 42% |
| No offer (of the falls with a house in the box): outside the cone / no house ahead | 37% / 33% | 35% / 28% | 65% / 18% | 32% / 35% |
| The roof below the sending player at the send, median (range) | **5.3 bh** (0.7 to 9.8) | 7.1 (1.0 to 9.8) | **5.9** (1.2 to 9.9) | 6.8 (1.7 to 9.4) |
| The lean on | 27% of the ticks | 0 | 51% | 0 |
| Run times | 6:33 to 6:59 | 6:55 to 7:19 | **6:08 to 6:16** | 6:41 to 7:19 |
| Roof sends past 600 or 45° (§6's hard row) | 0 | 0 | 0 | 0 |

1. **The lean wins back the box,** the row Game Design set it.
   - Falls with a house inside the box go from 23% to 61% alone, and from 20% to 69% with two.
   - Roof sends nearly double: 42 to 81 alone, 39 to 63 with two.
   - The roof sits closer to Game Design's aim of about 6 bh below the sender (median 5.3 alone, 5.9 with two).
2. **The band falls** (24% to 18% alone, 24% to 10% with two). The box now holds many falls whose house isn't ahead in the cone; most of those are row 2.
3. **With two players, runs end at 6:08 to 6:16** with the lean, against 6:41 to 7:19 without. That's inside target 5's 6 to 8 minutes but near its floor.
   - My earlier read on World's pending roof-cap (the start moved) had one two-player run at 5:54. It's in `summary.txt` for reference.
4. **The hard rows:** T24's seeded run sets no fold place above the chest and none under 3 bh over a roof. No roof send passes §6's bounds.

## Checks

On main c024d342e plus roof-cap-caller plus the three patches (records: `gates.txt`):
- **The golden doesn't move** (World's roof switch is off): regenerated, it's byte-equal to main's. Parity: golden check passed.
- Validate: 0 errors. Determinism lint ok. Ratchet 334.
- **horde_check: 282 of 282** (T24's 6 among them).
- These all pass:
  - horde_gates runs 0 to 12, and its jump row;
  - World's roof_send_check, brunt_check and pack_land_check;
  - launch_cone_check and launch_cuts_check;
  - horde_build_check, horde_body_check and horde_lone_check;
  - Camera's pile_calm_check and Simulation's fall_flight_check;
  - Controls' horde_refusals_test and target_tap_test.
- **Audio's horde_sound_check** reads 0 failed but logs 2 script errors. That's World's roof-cap, not this park: the same two on c024d342e plus roof-cap-caller without the lean. Its roof rows stage a spot as World's check used to, and World's box now finds none there. Reported to the EP before the push; Audio has since fixed it (668686d11).

## Limits

- **One scripted pad.** It chases the nearest body, so it follows the lean down. A person may not.
- **"Level with the chest"** is read as the place's feet level with the seat's, so their chests are level; the floor is the place's feet over the roof.
