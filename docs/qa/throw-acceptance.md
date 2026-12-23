# The throw: acceptance rows

QA, 22 December 2026, written before the build. **Nothing here has been run.** For "The throw" in [week-plan-2026-12-22.md](../ep/week-plan-2026-12-22.md), with [the rulings](../design/rulings-2026-12-22.md) §4, §5 and §8, [Combat's numbers](../combat/the-throw.md) and [World's first run](../world/pending/trench-paths/first-run.md).

The limits of 20% (size), half depth and 1 unit, and the 20% on the heap, are QA's first proposals; the 10 of 10, the 90% and the ground ahead are ruled, and TH-1's 80% is the Executive Producer's pass line. TH-4 to TH-7 and TH-19 are in `qa/godot/throw_rows.gd`, written for World's trench and its parked "all the way to the body". The rest wait for Encounter's switch.

## Rules for every row

- **The press is a press.** The right stick is held through the input path. A check that calls the send itself proves nothing about the throw.
- **The ground is measured, not the record.** Height at planet points along the body's recorded way, before and after. A record can exist and cut nothing (TR-8).
- **Every throw prints its own line:** seed, seat, fighter, tier, facing, slope, send, bounces, skid length, how it ended, trench at start, middle and end. No averages alone.
- **"No building ahead" means no building's near wall within 10 bh of the thrower as the stick is let go** (rulings §8; it said 15 until the same day). The planner's answer is still printed: today it offers BUILDING SMASH from much further (5 of 24 throws with none inside 45 bh, [the-throw.md](../combat/the-throw.md) §6), and once the rule is in, one offered past 10 fails the row.
- **A count of zero is INVALID, not a pass.** Each row has a control that must hold, or it gives no verdict.
- **The last line is read** (`N of N`), not the exit code.

## Counted rows

| Row | Passes when | Control | How it could pass while still broken, and the guard |
| :--- | :--- | :--- | :--- |
| **TH-1** goes along the ground | 10 of 10 at each of tiers 1 to 4: no bounce, on the ground from touch to stop, skid at least 80% of the probe's "along this ground" length for that spot and tier ([throw_probe.gd](../combat/runs/the-throw/throw_probe.gd); not Combat's table, which is for level ground). A hop off a crest is listed by itself with its length and is not averaged in | Switch off, the same ten do not (toward sends across) | Ten copies of one throw: use ten spots and seeds, both seats, both facings, all four fighters in turn, one spot across the seam. It drives but bounces at tier 3 or 4: count bounces. A 2 bh slide counts as "along": the length floor. Every hop called a crest: the ground there falls away, its place is printed, and so is the number set aside. A hop out of the dug trench is not a crest and counts. Holds that whiff dropped from the ten: print how many holds it took |
| **TH-2** the edge of "on the ground" | "On the ground" is within 1 bh of the ground and not flying (rulings §4, changed 22 December). Rival 0.9 bh up: along the ground. 1.1 bh up: across, as today. **Lying down and getting up: thrown.** Buried in a crater: as today, not along the ground. Just thrown and not up yet: across, no second throw (§7). 30 of 30 | Heights and the rival's state read back before the press. The same rival, once up and in control, is thrown; for the buried and just-thrown cases too | Only a rival placed exactly on the floor was tried; also one on a slope and one in a crater. Judged when the stick is let go and again when the blow lands, either one enough: also a rival who hops in between (still thrown) and one flying low (not thrown: bouncing, sliding, juggled and dropped all count as flying). A buried or just-thrown rival passing because the hold never fired: each case reads that the press was taken |
| **TH-3** a building only takes a near throw | Near wall at 9 bh from the thrower: into the building and reaching it, 10 of 10. Near wall at 11 bh: along the ground, 10 of 10 (on to the wall, if it stands on the slide's line) | The same spots and building, only the thrower's distance differs. At 9 the planner's answer is printed and names that building | On the range there is no town, so the row reads green on nothing: it needs its own town spots. The distance is to the near wall from the thrower at the release, not from the body or to the middle of the building. "Sent at" is not "arrived". Only one facing was tried: both |
| **TH-4** a trench in a fought match | Computer matches: every skid longer than two columns lowers the ground by at least half the ruled depth, from within a half width of the touch to within a half width and a column of where the body stops | The cut is wider than today's one column (today a skid already cuts a narrow groove, so "something is lower" proves nothing). At least 30 skids | Only long, staged throws are tried (today a short skid leaves nothing). Count by how the skid ended: stop, tumble, wall, brake, flip (a tumble loses its last stretch today). One good column in the middle counts as "a trench": every column is read. Six of twelve thrown skids left no record even with the trench off: unexplained, so no skid may be skipped |
| **TH-5** its size | Width and depth at mid-length within 20% of Combat's table, each tier, rock and soil; the hardest is wider than the lightest | Three tiers give three forces | A 36-wide groove passes "there is a trench" and falls between the drawn ground's points (TR-7) |
| **TH-6** the deeper end changes nothing (re-cut 22 December) | `data/biomes/trench.json thrown` on against off, trench on in both, **every tick**: place, height, speed and state within 0.5 units, same length in ticks, same ending. The old comparison, against nothing dug, is printed as a note with `stayDown` off and is no pass line: `stayDown` is wanted, and it keeps low hops down in the trench | The trench-on run did cut; every staged body carries the throw's mark, and the switch cut more in at least one throw | End points alone match while the middle differs. Both runs have the trench off by mistake: the control. The limit on what a body reads from its own groove stays 0.01 (it reads 1.61 today; do not loosen) |
| **TH-7** after it stops (re-cut 22 December) | 60 ticks after the stop the body stands on the ground (within 1 unit), has not snapped or floated, and gets up there. The ground under him is level (no more than 0.1 bh dug) and nothing is dug ahead of him: the trench slopes up to level under him ([ground-that-breaks.md](../design/ground-that-breaks.md) §1.9) | The trench is there 3 bh behind him | The closing cut digs under a lying body and leaves it hanging. Also throw the second player back along the first trench: no catch on its edge, and it gets no shallower |
| **TH-8** buildings still get hit | Bodies that hit a building, a match: at least 90% of switch off, paired seeds. The town rows of 7 December as they stand | Switch-off count at least 30, and full toward holds happen in the switch-on matches | Few toward holds happen, so nothing changes: report how many did. One body rattling on one wall inflates it: count body and building once a journey. **By kind** (crash through, glance, bounce, stop): a total can hold while one kind goes to zero. With the 10 bh rule some long smashes go: watch this row for it |
| **TH-9** the start | On every planet seed with a range, walking 45 bh ahead a column (32 units) at a time, level to 10° uphill, and at every column `h3 >= h0 + 2.1 (h1 - h0) - 1.8`; from 20 bh on, `h2 >= h0 + 1.4 (h1 - h0) - 1.8` (rulings §8.1: h0 here, h1 one column on, h2 two, h3 three, in units). Both ways for two players, both standing, tier 3. Where no spot passes the whole way, the one that fails furthest out, never inside 25 bh: those seeds are listed with the distance | The range is one (bones on). The same walk over ground Combat saw throw a body up (the-throw.md §6) does not pass | A straight line from end to end hides a crest: read every column, the far stretch with its own test. Read across the seam. Checked at the start but the throw comes later: walk it again at the moment of each throw |
| **TH-10** same every time | Two runs of one seed give the same hash; a rewind across a skid gives the same trench | The rewind did re-run cutting ticks | The rewind lands between cuts and re-runs none |
| **TH-11** how often | Reported, switch off and on: full toward holds that land on a rival on the ground, a match; skids with a trench, a match | | No pass line yet. Nobody has counted it, and it decides whether this is a moment or a rarity |
| **TH-19** the heap | The highest rise of the ground past where the body stopped is half the depth where it touched: 0.4, 0.6, 0.8 and 1.1 bh at tiers 1 to 4, within 20%, on rock and soil. The body lies against it, not on it | The same ground, read before the throw, rose by nothing | A heap record exists and adds nothing to the ground. It is measured against the depth at the stop, which is half the depth at the touch. It arrives before the body does. A side reaches 45°. Ice and sand are printed and not judged |

## Crests and slopes (WAITING: World builds them after the milestone, unless it turns out small)

[Rulings §8.2](../design/rulings-2026-12-22.md). Until then TH-1 lists a hop off a crest by itself.

| Row | Passes when | Control | How it could pass while still broken, and the guard |
| :--- | :--- | :--- | :--- |
| **TH-20** a low crest is cut, tiers 1 to 4 (waiting) | Never leaves the ground, no gap in the trench, length within 10% of the sum with the crest's cost (a crest half as high as the trench is deep slows half as much again) | The same crest with the cut off does throw the body up | The crest was too small to throw anyone: the control. Staying down by stopping at the crest: the length. A gap one column wide: every column is read. The sum uses the measured crest height and depth, printed |
| **TH-21** a straight slope down, 5, 10 and 20° (waiting) | The same | With the cut off the body does leave the ground at tier 3 from 4° down | Only one tier or one facing. A slope so short the body never drops away. The slope is read from the ground, not from the spot's name |
| **TH-22** a ramp, 15° up and down (waiting) | Leaves the ground, lands, the trench goes on. Slides at least as far as on level ground, within 10%. No blow or catch lands before the stop | The level throw of the same tier, paired | Cut through like a low crest, so it never leaves: the airborne ticks are printed. The hop ends the throw: the stop is the final one, and it uses up no bounce. Nobody was near enough to try a blow: at least 10 chases started |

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
