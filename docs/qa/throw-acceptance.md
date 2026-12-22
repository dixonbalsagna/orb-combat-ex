# The throw: acceptance rows

QA, 22 December 2026, written before the build. **Nothing here has been run.** For "The throw" in [week-plan-2026-12-22.md](../ep/week-plan-2026-12-22.md), with [the rulings](../design/rulings-2026-12-22.md) §4 and §5, [Combat's numbers](../combat/the-throw.md) and [World's first run](../world/pending/trench-paths/first-run.md).

The limits of 20% (size), half depth and 1 unit, and the 20% on the heap, are QA's first proposals; the 10 of 10, the 90% and the ground ahead are ruled, and TH-1's 80% is the Executive Producer's pass line. TH-4 to TH-7 and TH-19 are written for World's parked trench (`qa/godot/throw_rows.gd`, by reading, not run). The rest wait for Encounter's switch.

## Rules for every row

- **The press is a press.** The right stick is held through the input path. A check that calls the send itself proves nothing about the throw.
- **The ground is measured, not the record.** Height at planet points along the body's recorded way, before and after. A record can exist and cut nothing (TR-8).
- **Every throw prints its own line:** seed, seat, fighter, tier, facing, slope, send, bounces, skid length, how it ended, trench at start, middle and end. No averages alone.
- **"No building ahead" means the planner offers no BUILDING SMASH there,** read from its printed answer. A clear stretch does not settle it: Combat saw it offered in 5 of 24 throws with no building inside 45 bh ([the-throw.md](../combat/the-throw.md) §6). Game Design may add a distance to the rule.
- **A count of zero is INVALID, not a pass.** Each row has a control that must hold, or it gives no verdict.
- **The last line is read** (`N of N`), not the exit code.

## Counted rows

| Row | Passes when | Control | How it could pass while still broken, and the guard |
| :--- | :--- | :--- | :--- |
| **TH-1** goes along the ground | 10 of 10 at each of tiers 1 to 4: no bounce, on the ground from touch to stop, skid at least 80% of the probe's "along this ground" length for that spot and tier ([throw_probe.gd](../combat/runs/the-throw/throw_probe.gd); not Combat's table, which is for level ground). A hop off a crest is listed by itself with its length and is not averaged in | Switch off, the same ten do not (toward sends across) | Ten copies of one throw: use ten spots and seeds, both seats, both facings, all four fighters in turn, one spot across the seam. It drives but bounces at tier 3 or 4: count bounces. A 2 bh slide counts as "along": the length floor. Every hop called a crest: the ground there falls away, its place is printed, and so is the number set aside. A hop out of the dug trench is not a crest and counts. Holds that whiff dropped from the ten: print how many holds it took |
| **TH-2** the edge of "standing" | "Standing" is up, in control and within 1 bh of the ground. Rival 0.9 bh up: along the ground. 1.1 bh up: across, as today. **Lying down:** not thrown, the same as switch off. 30 of 30 | Heights and the rival's state read back before the press. The same rival, once up and in control, is thrown | Only a rival placed exactly on the floor was tried; also one on a slope and one in a crater. "Near the ground" passes a body lying on it. Also try one getting up and one just stopped from a skid: not yet in control is not standing |
| **TH-3** the building exception | A building smash ahead that would arrive: 10 of 10 go into the building and reach it | The planner's answer is printed and names a building | On the range there is no town, so the row is empty and reads green: it needs its own town spots. "Sent at" is not "arrived" |
| **TH-4** a trench in a fought match | Computer matches: every skid longer than two columns lowers the ground by at least half the ruled depth, from within a half width of the touch to within a half width and a column of where the body stops | The cut is wider than today's one column (today a skid already cuts a narrow groove, so "something is lower" proves nothing). At least 30 skids | Only long, staged throws are tried (today a short skid leaves nothing). Count by how the skid ended: stop, tumble, wall, brake, flip (a tumble loses its last stretch today). One good column in the middle counts as "a trench": every column is read. Six of twelve thrown skids left no record even with the trench off: unexplained, so no skid may be skipped |
| **TH-5** its size | Width and depth at mid-length within 20% of Combat's table, each tier, rock and soil; the hardest is wider than the lightest | Three tiers give three forces | A 36-wide groove passes "there is a trench" and falls between the drawn ground's points (TR-7) |
| **TH-6** the way is unchanged | Trench on against nothing dug, **every tick**: place, height, speed and state within 0.5 units, same length in ticks, same ending | The trench-on run did cut (TH-4 holds on it) | End points alone match while the middle differs. Both runs have the trench off by mistake: the control. The limit on what a body reads from its own groove stays 0.01 (it reads 1.61 today; do not loosen) |
| **TH-7** after it stops | 60 ticks after the stop the body stands on the trench floor (within 1 unit), has not snapped or floated, and gets up there | The floor is lower than the ground was | The closing cut digs under a lying body and leaves it hanging. Also throw the second player back along the first trench: no catch on its edge, and it gets no shallower |
| **TH-8** buildings still get hit | Bodies that hit a building, a match: at least 90% of switch off, paired seeds. The town rows of 7 December as they stand | Switch-off count at least 30, and full toward holds happen in the switch-on matches | Few toward holds happen, so nothing changes: report how many did. One body rattling on one wall inflates it: count body and building once a journey. **By kind** (crash through, glance, bounce, stop): a total can hold while one kind goes to zero |
| **TH-9** the start | On every planet seed with a range: 45 bh ahead, no more than 10° uphill or 20° downhill, no sharp crest, both sides for two players; both standing; tier 3 | The range is one (bones on) | A straight line from end to end hides a crest: read every column. Checked at the start but the throw comes later: measure the slope again at the moment of each throw |
| **TH-10** same every time | Two runs of one seed give the same hash; a rewind across a skid gives the same trench | The rewind did re-run cutting ticks | The rewind lands between cuts and re-runs none |
| **TH-11** how often | Reported, switch off and on: full toward holds that land on a standing rival, a match; skids with a trench, a match | | No pass line yet. Nobody has counted it, and it decides whether this is a moment or a rarity |
| **TH-19** the heap | The highest rise of the ground past where the body stopped is half the depth where it touched: 0.4, 0.6, 0.8 and 1.1 bh at tiers 1 to 4, within 20%, on rock and soil. The body lies against it, not on it | The same ground, read before the throw, rose by nothing | A heap record exists and adds nothing to the ground. It is measured against the depth at the stop, which is half the depth at the touch. It arrives before the body does. A side reaches 45°. Ice and sand are printed and not judged |

## The dig (LT on the ground; built after the milestone)

[Rulings §7](../design/rulings-2026-12-22.md). **TH-16 and TH-17 can be checked with the first version of the throw.** The others wait for the dig. LT is pressed through the input path, like the right stick.

| Row | Passes when | Control | How it could pass while still broken, and the guard |
| :--- | :--- | :--- | :--- |
| **TH-12** the dig | LT held from before the touch: stops 25 to 40% sooner and at least 65% as far, 10 of 10 at each tier | The same ten throws without LT | LT set in code. It bites before its window (8 to 20 ticks after the touch): print the tick it first bites. One flat spot ten times: ten spots, each paired with itself |
| **TH-13** late, and none left | Tier 3, LT from tick 40: 20 to 30% sooner. No energy from the start: 15 to 25% sooner | TH-12's undug throws on the same spots | Energy refills during the slide: print it every tick. "No energy" set once and then ignored: the drain reads 0 |
| **TH-14** up at the stop | In control on the tick it stops, never tumbling or down. A guard, a dodge and a strike pressed in the last 20 ticks each come out first, 10 of 10 each. LT still held: no dash and no zip | The same throw without LT does lie down | Only a press made after the stop was tried. "In control" read from a flag: it counts when the action comes out. Guard held since before the throw passes by itself: it takes a new press |
| **TH-15** hands off | No blow or catch from touch to stop. After a dig, the chase's first blow is 12 ticks or more after control | At least 20 chases started, some arriving before the stop | Nobody chased, or every chase arrived late. Energy shots do hit: none sends the body again before it is up |
| **TH-16** nothing pressed | Switch on, LT never held: the same as switch off, every tick | A dug throw on the same spot does differ | Both runs had the switch off: read the switch back in each |
| **TH-17** no loop | One side throws again and again, the other presses nothing, 60 s: never thrown twice without control between | At least 5 throws landed | The thrower was out of reach, or the other side never got up. Count attempts made on a body that is down |
| **TH-18** the dug trench | Width and depth as undug, within 10%, at the touch and at the end. No thin furrow. The heap as tall as the undug one, within 10%. The trench still reaches the body (TH-4) | The undug trench on the same spot | Measured from the record, not the ground. "Heap" read where the undug one stopped: the dug skid is shorter, so each is measured at its own end. "No thin furrow" judged by the record's narrowest: the last columns of ground are read for width |

**Reported with the dig:**
- Beside TH-11: how often a thrown player digs, and what happens in the second after the stop.
- **Match length, dig on and off** (computer duels, paired seeds, Medium and Hard: median, spread and the share under 5 minutes), since it applies to every skid. How often the computer dug at each level (ruled 20, 50, 80% of its chances), so a length that did not move is not an AI that never dug.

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
| With the dig: touch + 20 and + 45 | Is it plain the thrown one tries something, and that it works? | The pose plays whether or not LT is held: watch both |
| With the dig: the stop | Two hand furrows in the floor, a wide blunt end right at the heap with no thin furrow, up at once | The body pops upright |

- **Pictures on their own prove nothing:** watch the whole throw as a clip with sound, then the frames.
- **A staged picture can flatter.** One of the clips comes from a computer match, not from a placed throw.
- **Side by side with today** (ADR 0010).
