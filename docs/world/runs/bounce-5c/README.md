# 5c.bounces and 5c.firstContacts: the cause (World, 2026-12-02; QA's finding, the EP's brief)

QA's batch (records.gd, whole-ring planets, the computer at Easy), 20 seeds, read with qa/godot/bands.js (`bounce_read.js.txt`):

| Tree | Switches | Bounces a bounced journey (band 1.2 to 2.0) | First contacts: skid or tumble / bounce / slam |
| :--- | :--- | :--- | :--- |
| cf909e93 (14 Nov) | as shipped | **1.88** | 51 / 13 / 22 |
| 69ef6487, 78081692 (22 Nov), 0448fc5b (25 Nov) | as shipped | 1.07, 1.02, 1.04 | 22 / 24 / 20; 12 / 33 / 31; 15 / 30 / 21 |
| eed10810 (today) | as shipped | **1.11** | 25 / 30 / 17 |
| eed10810 | contact `settle` off | 1.07 | 25 / 28 / 17 |
| eed10810 | the setup's `power` off | 1.19 | **49 / 7 / 24** |
| eed10810 | `power` off and `settle` off | **1.56** | 30 / 17 / 19 |

**Cause: two rulings that landed together on 20 November (GW1a), not an accident.**
- The one energy model (`power`) turned the first-contact mix round: with it off, skids outnumber bounces 49 to 7, as before.
- `data/biomes/contact.json` `settle` (Orb's first play: a launched body that hits the ground digs or stops) caps the ground bounces a send may take at 0, 0, 1, 1 by tier.
- Both must be off to put bounces back in the band (1.56). Neither alone does it.
- The rest of the gap to 1.88 is later drift I have not traced (the ground and the director moved between those dates).

I have not proved why the energy model makes more first contacts bounces. Steeper or faster arrivals is my guess.

*2026-12-02 (QA): the records tool misread how a journey ends from 2026-10-18 to today (fixed, 8d3f316f). The ENDING rows in this folder's files are affected; the bounce and first-contact rows, and the cause above, are not.*
