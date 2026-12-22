# The throw: acceptance rows

QA, 22 December 2026, written before the build. **Nothing here has been run.** For "The throw" in [week-plan-2026-12-22.md](../ep/week-plan-2026-12-22.md), with [the rulings](../design/rulings-2026-12-22.md) §4 and §5, [Combat's numbers](../combat/the-throw.md) and [World's first run](../world/pending/trench-paths/first-run.md).

The limits of 80% (length), 20% (size), half depth and 1 unit are QA's first proposals; the 10 of 10, the 90% and the ground ahead are ruled. No check is written yet: Encounter's switch is not built.

## Rules for every row

- **The press is a press.** The right stick is held through the input path. A check that calls the send itself proves nothing about the throw.
- **The ground is measured, not the record.** Height at planet points along the body's recorded way, before and after. A record can exist and cut nothing (TR-8).
- **Every throw prints its own line:** seed, seat, fighter, tier, facing, slope, send, bounces, skid length, how it ended, trench at start, middle and end. No averages alone.
- **A count of zero is INVALID, not a pass.** Each row has a control that must hold, or it gives no verdict.
- **The last line is read** (`N of N`), not the exit code.

## Counted rows

| Row | Passes when | Control | How it could pass while still broken, and the guard |
| :--- | :--- | :--- | :--- |
| **TH-1** goes along the ground | 10 of 10 at each of tiers 1 to 4: no bounce, on the ground from touch to stop, skid at least 80% of Combat's length for that tier and ground | Switch off, the same ten do not (toward sends across) | Ten copies of one throw: use ten spots and seeds, both seats, both facings, all four fighters in turn, one spot across the seam. It drives but bounces at tier 3 or 4: count bounces. A 2 bh slide counts as "along": the length floor. Holds that whiff dropped from the ten: print how many holds it took |
| **TH-2** the edge of "standing" | Rival 0.9 bh up: along the ground. 1.1 bh up: across, as today. 20 of 20 | Heights read back before the press | Only a rival placed exactly on the floor was tried; also try one on a slope and one in a crater |
| **TH-3** the building exception | A building smash ahead that would arrive: 10 of 10 go into the building and reach it | The planner's answer is printed and names a building | On the range there is no town, so the row is empty and reads green: it needs its own town spots. "Sent at" is not "arrived" |
| **TH-4** a trench in a fought match | Computer matches: every skid longer than two columns lowers the ground by at least half the ruled depth, from within a half width of the touch to within a half width and a column of where the body stops | Trench off, the same skids lower nothing. At least 30 skids | Only long, staged throws are tried (today a short skid leaves nothing). Count by how the skid ended: stop, tumble, wall, brake, flip (a tumble loses its last stretch today). One good column in the middle counts as "a trench": every column is read. Six of twelve thrown skids left no record even with the trench off: unexplained, so no skid may be skipped |
| **TH-5** its size | Width and depth at mid-length within 20% of Combat's table, each tier, rock and soil; the hardest is wider than the lightest | Three tiers give three forces | A 36-wide groove passes "there is a trench" and falls between the drawn ground's points (TR-7) |
| **TH-6** the way is unchanged | Trench on against nothing dug, **every tick**: place, height, speed and state within 0.5 units, same length in ticks, same ending | The trench-on run did cut (TH-4 holds on it) | End points alone match while the middle differs. Both runs have the trench off by mistake: the control. The limit on what a body reads from its own groove stays 0.01 (it reads 1.61 today; do not loosen) |
| **TH-7** after it stops | 60 ticks after the stop the body stands on the trench floor (within 1 unit), has not snapped or floated, and gets up there | The floor is lower than the ground was | The closing cut digs under a lying body and leaves it hanging. Also throw the second player back along the first trench: no catch on its edge, and it gets no shallower |
| **TH-8** buildings still get hit | Bodies that hit a building, a match: at least 90% of switch off, paired seeds. The town rows of 7 December as they stand | Switch-off count at least 30, and full toward holds happen in the switch-on matches | Few toward holds happen, so nothing changes: report how many did. One body rattling on one wall inflates it: count body and building once a journey. **By kind** (crash through, glance, bounce, stop): a total can hold while one kind goes to zero |
| **TH-9** the start | On every planet seed with a range: 45 bh ahead, no more than 10° uphill or 20° downhill, no sharp crest, both sides for two players; both standing; tier 3 | The range is one (bones on) | A straight line from end to end hides a crest: read every column. Checked at the start but the throw comes later: measure the slope again at the moment of each throw |
| **TH-10** same every time | Two runs of one seed give the same hash; a rewind across a skid gives the same trench | The rewind did re-run cutting ticks | The rewind lands between cuts and re-runs none |
| **TH-11** how often | Reported, switch off and on: full toward holds that land on a standing rival, a match; skids with a trench, a match | | No pass line yet. Nobody has counted it, and it decides whether this is a moment or a rarity |

## Looked at by eye

Tier 3, the fight's own camera, default settings (Reduce flashing on). Once on each ground that ships, facing both ways. Ticks are at 60 a second; the tier 3 slide on rock lasts about 100.

| Frame | Ask | Could look right and be wrong |
| :--- | :--- | :--- |
| Release − 6 | Is it plain a throw is coming? | |
| Touch + 2 | Has the ground opened where the body hit, wider than the trench? | The scoop is never cut today |
| Touch + 20 | Trench behind, body in front and not inside the ground; slabs low, fighters still the brightest | Slabs hide a gap behind the body |
| Mid-slide | Bent beds on the cut face; the far edge readable | Right on rock only |
| Stop − 2 | Does the trench reach the body? | A piece is cut only once the body is well past, so there is a gap that closes later |
| Stop + 30 | Body lies, then rises, in the end of its own trench | |
| Stop + 180 | Same trench: nothing popped, healed or changed shape | Edges move as the camera pulls back (CR-4: budgets for drawn holes) |
| After the line turns, back again | Same trench, same place | Faults of CR-5 and SV-17's family |

- **Pictures on their own prove nothing:** watch the whole throw as a clip with sound, then the frames.
- **A staged picture can flatter.** One of the clips comes from a computer match, not from a placed throw.
- **Side by side with today** (ADR 0010).
