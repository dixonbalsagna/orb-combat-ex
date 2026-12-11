# roof-send-horde: the horde's side of the roof send (re-cut: ration 120, the in-town fold, the no-offer read)

Encounter, 2026-12-11. Re-cut on main 52fc6c252 with Game Design's §5 (`docs/design/rulings-2026-12-11.md`), after Simulation's roof-start-setup (489b5fa8e) and fall-flight (63e7e4eab) landed. Records: `docs/director/runs/52fc6c25/roof-send-horde/`. The first cut's records and the crater trace stay in `docs/director/runs/275bb15c/roof-send-horde/`.

**Apply order:** these three patches apply to main 841f5be26, where GB-020 has landed (f3d26a07f); the files come out identical to the tree I tested. Tools' `docs/tools/pending/horde-roof-required/` goes in the same commit (both orders were checked).

**The brief** (§5, and the EP's word on the grants and Simulation's setup move):
- the ration at 120 ticks a seat, back toward 180 while the start town is down to fewer than 3 houses before wave 6;
- the in-town fold: while a house is in roof reach, two in three of the pack's places sit on the side of the player facing the nearest houses, and the player is never moved;
- the read with the no-offer breakdown, alone and with two apart;
- force ×1.25 for a roof send only, if still short;
- the minimum angle stays 10°, and the plan share is reported, not banded;
- my first-tick move dropped, now that Simulation's match setup moves the seats.

## The parts

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `roof-send-horde.patch` | Encounter | `sim/director/horde.gd`, `sim/director/launch.gd`, `sim/director/tools/horde_check.gd` (T18, 12 rows) | fef74eefe113cefa568ab31763add38d44860225 |
| `grant-simulation-horde-roof.patch` | **Simulation (a grant: `data/fight/horde.json`)** | The `roof` block: `bonus` 20, `rationTicks` 120, `forceMul` 1.0, `town` {`minHouses` 3, `beforeWave` 6, `rationTicks` 180}, `fold` {`places` 2, `everyTicks` 10}, and its note | 600637e9a770a5946da4965e804d73e506ca3fe6 |
| `grant-tools-horde-roof.patch` | **Tools (a grant)** | `tools/schemas/fight-horde.schema.json` (`roof`, closed), `tools/fixtures/cases.json` (three bent cases), `tools/fixtures/virtual/data/fight/horde.json` (the self-test's copy) | cc92675b5bcdf32a577f60d2eab4700baa188510 |

These replace the first cut's grants (645ee2d4, 6e92347c): the block's shape changed (the lean is gone; `town`, `fold` and `forceMul` are new). Land them together: the data needs its schema.

## What it does (only with World's switch on)

- **The offer** (`DirLaunch._roofOffer`, asked only by `DirHorde._send`), as in the first cut:
  - World's roof candidates, each ahead (never back through the launcher) and inside the blow's 20° cone;
  - then the care order, then `aimDown` until the first plan;
  - that plan is the one ROOF SMASH, scored `bruntScore` plus `roof.bonus`.
- **Its reason:** `DirLaunch.roofWhy` says how far the best house got: no house in reach, no house ahead, outside the cone, no arc plan, or offered. The checks run in the same order as before and keep the same houses, so nothing else changes.
- **The ration:** 120 ticks a seat (`rationTicks`). It's `town.rationTicks` (180) while the start town has fewer than `town.minHouses` (3) houses standing before wave `town.beforeWave` (6): §5's "the town comes first".
- **The force:** a roof send is aimed and flown at `forceMul` of the fall's force. It's 1.0: the read below shows 1.25 doesn't help. Every other fall keeps the knock-out force.
- **The start:** Simulation's match setup has already put the first seat on World's spot, so my first-tick move is gone. The first live tick only reads the town (its place, the spot, the houses standing near it) for the town's ration and says "PILE-ON START" in the feed. T18 shows the read moves the seat 0 units.
- **The fold:**
  - every `fold.everyTicks`, each seat in the fight reads its nearest house in roof reach (World's `roofCandidates`, nearest first) and keeps its side (+1 or −1, or 0 with none);
  - pack places 0 and 1 of every three (`fold.places` 2) arrive from that side and circle on it, while the third keeps its own circle and a keyed arrival side;
  - **the player is never moved, pulled or walled.**
- **State:** five seat integers after the hold's, sized only with the roof on, so every hash with it off is as it was. The first cut's last-reach integer became the fold's side. No `fighters[0]` or `[1]`.
- **Tests and reads only:** `DirHorde.roofWhyForTests`. A closed ration's fall still reads its reason (`DirLaunch.roofDry`: the offer is read, nothing is added), and every seat's felling send is logged. T18 shows a run's hash is the same with it on and off.

## The read (`summary.txt`; the mixed pad, whole runs, 6 seeds alone, 4 with two)

The band is Game Design's: ROOF SMASH over heavy falls with a standing house in roof reach below, 25 to 45%.

| | Falls with a house in reach | **The band** | First 30 s | No house ahead | **Outside the cone** | No arc plan | Ration closed | Offered, another chosen | Aimed roofs with a plan | Start town, waves 1 → 8 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| As it lands, alone | 5% (42) | **36%** | 36% | 7% | 29% | 5% | 21% | 2% | 89% | 14 → 2 by wave 2 |
| As it lands, two | 4% (31) | **39%** | 39% | 32% | 3% | 6% | 6% | 13% | 89% | 14 → 2 |
| Pack landing on, alone | **90%** | **14%** | 40% | 18% | **57%** | 2% | 4% | 5% | 92% | 14 → 8 |
| Pack landing on, two | **100%** | **8%** | 36% | 15% | **70%** | 1% | 2% | 4% | 93% | 14 → 8 |
| Pack landing on, fold off, alone | 47% | 17% | 23% | 36% | 25% | 10% | 7% | 5% | 70% | 14 → 8 to 14 |
| Pack landing on, ×1.25, alone | 100% | 13% | 38% | 13% | 64% | 1% | 4% | 6% | 95% | 14 → 8 |
| Pack landing on, ×1.25, two | 98% | 8% | 34% | 15% | 69% | 1% | 2% | 6% | 95% | 14 → 8 |

1. **As it lands, the band reads in it** (36% alone, 39% with two), but only in wave 1. Pack landings' craters take the start town down to 2 houses by wave 2: the first cut's trace. World's pack-landing rule is on main, switched off.
2. **With World's pack landing on, the town holds** (14 → 8) and **the fold keeps the fight by it.** Falls with a house in reach go from 47% to 90% alone, and roof sends from 64 to 97 over six runs. But the band is short: 14% alone, 8% with two.
3. **The loss now is the cone:** 57% of those falls alone, 70% with two. "Outside the cone" means the house's depth off the blow's line is more than tan 20° times its distance along it (`_coneAt`, in plan).
   - The fold brings bodies close to the houses, where a back-row house falls outside the cone.
   - The ration (2 to 4%), the arcs (1 to 2% with no plan; World's plan fix gives 92 to 95% of aimed roofs a plan) and the bonus (4 to 6% offered and passed over) are small.
4. **×1.25 doesn't help:** 13% alone, 8% with two. A stronger flight can't put a house inside the cone, so `forceMul` stays 1.0.
5. **The plan share is reported, not banded:** 89 to 95% with the fold.

**What's left is Game Design's:** the cone stays 20° by their ruling, and the cone is the loss. Possible next levers, for Game Design to rule:
- a roof-only depth allowance;
- a fold that keeps the folded places further along the line from the houses, so a house sits inside the cone;
- reading the band with World's pack landing on, the way Orb's build would have it.

## The rows (horde_check T18, 12 rows, all pass)

- **The start:** on, the first seat starts on World's spot (Simulation's setup); the first tick moves it 0 units; the town is kept (13 houses near the spot) and said in the feed. Off, no town is kept.
- **The offer:** a felled fodder over the start town's houses is offered ROOF SMASH and, with its bonus forced, takes it. The house is 829 units off (reach 2,250), ahead, its roof below; the ration mark is set; `roofWhy` reads "offered".
- **The ration:** a second fall at once offers no roof; one 120 ticks later does.
- **The fight:** a fight's launch is never offered ROOF SMASH, while the control (a pack fall's ask) is.
- **The force:** at `forceMul` 1.25 the same roof send leaves at 2,059 against 1,695 (×1.22), still ROOF SMASH.
- **The town:** 120 ticks after a roof send, the ration is still closed with 2 houses in wave 1; open with 3, or in wave 6; open 180 ticks after.
- **The fold:**
  - by the start town (10 houses in reach), the seat's side faces the nearest house; places 1 and 2 fold to it and the third doesn't;
  - where no house is in reach, nothing folds;
  - it never moves the player (250 ticks equal with the fold and without), while the pack moves.
- **The no-offer read:** with it on, the run's hash is the one it has off. 28 sends read every kind of reason.
- **Off:** with World's switch off, even a pack fall's ask offers no roof.

## Checks (main 52fc6c252 + gb020-shrug as it landed + Tools' roof-required + these three)

Records: `gates.txt`.
- **The golden doesn't move:** regenerated, it's byte-equal to main's. Parity: golden check passed.
- Validate: 354 files, 0 errors. Its self-test passes 10,550 of 10,550, with the three bent cases refused. Determinism lint ok. Ratchet 334, as main.
- **horde_check: 250 of 250** (T18's 12 and GB-020's T19 among them).
- These all pass:
  - horde_gates runs 0 to 12, and its jump row with its negative control;
  - World's roof_send_check, brunt_check and pack_land_check;
  - launch_cone_check and launch_cuts_check;
  - Simulation's horde_build_check (its roof-start row), horde_body_check, and fall_flight_check with its negative control;
  - horde_lone_check;
  - Audio's horde_sound_check;
  - Controls' horde_refusals_test and target_tap_test.

## Limits and notes

- **One scripted pad** (the mixed one), 6 seeds alone and 4 with two. "First 30 s" counts run ticks up to 1,800.
- **Pack landing on** is World's `packland.json` switch set in memory, as in the first cut. Main ships it off.
- **No new look.** The roof's break and its look gate are Rendering's. The fold changes where pack bodies circle while a house is in reach, with the roof switch on only.
- **Saved Pile-On matches won't play.** The `roof` block changes horde.json's text, so the replay's data hash changes.
- **The pity counter** still reads BUILDING SMASH only, as the EP approved for the first cut.
