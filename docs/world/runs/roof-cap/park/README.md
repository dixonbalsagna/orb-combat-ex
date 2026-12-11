# Park: a roof must be within 10 bh below and 10 bh aside of the player (World; Game Design's rulings 2026-12-11 section 8)

A roof is a candidate only if its contact is at most `capBelowBh` below and at most `capAsideBh` aside of **the player whose blow sent the body** (`data/biomes/roof.json`, both 10). The 30 bh reach from the body and the 1 bh minimum drop stay. Off with the roof send; nothing changes while it is off.

| Patch | Whose | Files |
| :--- | :--- | :--- |
| `roof-cap.patch` | World | `sim/world/brunt.gd`, `data/biomes/roof.json`, `sim/world/tools/roof_send_check.gd`, `pack_land_check.gd` |
| `grant-tools-roof-cap.patch` | Tools (grant, same commit) | `tools/schemas/biomes-roof.schema.json` (three keys), `tools/fixtures/cases.json` (three cases) |

Both apply on `80698c38b`. No `sim/core` or director line.

## What it does

- **`roofCandidates(S, D, A = null)`:** with the sender A, a house is listed only if its roof is at most 10 bh below him and its nearest wall at most 10 bh aside of him. Without A, as before. **Encounter must pass A** (`sim/director/launch.gd`, the roof offer). The fold's own read (`horde.gd`) keeps asking without A, if it should.
- **`aimDown`** checks the real contact point against the box and tries the next arc if one lands outside it. So **no roof send outside the box can exist, whatever the caller asks.**
- **`roofStart` is unchanged** (Game Design: the cap limits a send, not the start). It counts sends within the 30 bh reach, as landed.

Measured at the send (the planner's moment). At the contact tick the player has moved: see below.

## The arcs now matter (new)

Inside the box, a house whose near wall is close to the edge of it has **only its near wall to touch**: its roof middle is outside. The three roof arcs then found nothing. So the arcs now also aim at the **top third of the near wall** (`aimWall`, three points): six arcs, as section 4 asked.

| On the check's 252 test spots, aimed roofs with a plan | |
| :--- | ---: |
| Three roof arcs only | 31 of 57 (54%) |
| With the wall arcs | **55 of 57 (96%)**, 27 by the wall |

My earlier finding (`docs/world/pending/roof-arcs/`: more arcs add nothing) was true for the old rule, where most roofs were too far for any angle. With the box the near wall is often the only legal contact, and the wall arcs are what finds it. A sweep of every angle finds 1 more (the check allows 2%).

## Real falls (`docs/world/runs/roof-cap/results.txt`)

Four seeds, the game's setup, roof send and pack landing on, the horde's own roof offers:

| | With the box | Without it |
| :--- | ---: | ---: |
| Pack falls | 152 | 168 |
| A house in the body's 30 bh reach | 134 (88%) | 163 |
| **A house inside the box (the band's "could")** | **61 (40%)** | 163 |
| Roof sends | 18 (12% of falls; **30% of falls with a house in the box**) | 50 |
| **Contact depth below the player, median** | **5.1 bh** (range -1.1 to 12.1) | **16.7** (1.7 to 61.6) |
| Contact aside, median | 7.0 (up to 9.6) | 9.9 (up to 27.8) |

- **The lean down has to win back the box:** only 40% of falls have a house inside it. Of those, 30% become roof sends, inside the band's 25 to 45%.
- **Seen from the contact tick the box can read slightly over:** the plan holds it where the player was at the send, and he moves in the half second of the flight. The worst of 18 was 12.1 bh below him at contact (and one, -1.1, a little above: he had dived). The row is judged at the send.

## The start pick

Unchanged, as landed: the same pick on every planet (planet 7: 12 houses in reach, 4 with a send, 4,269 units from the game's start; planets 12, 3, 13 and 17: 28,701, 14,572, 55,152 and 5,936 units). The spot's own hittable houses can lie 10 to 30 bh away, outside the box: in the check's world the pair standing on the exact start point has none inside it. Along the start town, 2 of 5 places 750 units apart have one (19 houses in all). The fight moves, and the pack lean (Encounter) keeps it by the roofs.

## Rows

- `roof_send_check`: no contact outside the box (0 of 55; below the player 2.3 to 9.7, median 6.8; aside up to 10.0); houses beyond the box get no plan and no listing (58 asked, 0 planned, 0 listed); the other rows as before. **Negative control** (the box widened to 99): 300 of 310 contacts outside, 58 of 58 listed; the depth rows fail too.
- Plan share row: 96.5% of aimed roofs.
- The test spots moved to the box's scale (the old ones put the contact 1,400 or more aside).
- The start-town row reads along the town (five places 750 units apart; at least 2 with a plan) because the exact start point has its hittable houses beyond the box.
- `pack_land_check` now stands the player by the body when it asks for plans (it used to measure the box from wherever the seat started).

## Cost

A fall's whole aim: **4.3 ms at the 95th percentile** (the limit is 10); one house 6.0 ms. A quiet PC.

## Checks

`roof_send_check`, `pack_land_check`, `brunt_check` 0 failed; validator, its self-test and the check list pass. GDScript parity with the switch off: golden check passed (on a frozen copy of the final patch over `80698c38b`).
