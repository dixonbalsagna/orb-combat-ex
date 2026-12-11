# Ballistic shots: brief 4 of the combat overhaul, steps 1 to 3, ruled

Game Design, 2026-11-28, for the EP and Simulation. It rules the per-kind numbers for the directive's section 2 (`docs/ep/proposals/combat-overhaul-directive.md`, "The ballistic hybrid"), steps 1 to 3: seeking shots, lobs and the charged shot. Steps 4 and 5 (the beam as a stream; mines and deflections) aren't here.

**Orb:** "homing shots... need to be aimed and travel in a ballistic simulation like everything else".

**Everything sits behind one switch, `shots.json` `ballistic.enabled`, off on main.** Off, nothing changes and the golden doesn't move.

**What the code says today** (read for this page):
- Every shot the director fires at a rival is a seeker (`shots.gd` `fire`, `o.target`), which arrives on a set tick whatever he does. That covers the bolt (X) and the charged shot (the heavy blast, and the Driver's levels). Ground and water don't stop it.
- The lob is a fixed-time arc to a point.
- A launched fighter falls at 1,000 units a second squared (`fighter.gd` `DROP_GRAV`). A body height (bh) is 75 units.
- LT's dash works at any range: about 1,000 units a second on its first tick, flat out (3,500) by tick 12 (`power.json` `dash`). The slip moves at most 1.5 bh.

## 1. The numbers, per kind

| Kind | What fires it | Gravity share | Drag | Turn rate | Touch radius |
| :--- | :--- | ---: | ---: | ---: | ---: |
| `bolt` | X (E20), the stream | 0 | 0 | **3° a tick** | 14 (today's) |
| `arc` | any other seeking kind | 0 | 0 | 3° a tick | 20 (today's) |
| `charged` | B tapped (E41), the Driver (E124 to E127) | **0.15** | 0 | **2° a tick** | 30 (today's) |
| `lob` | Y (E30) | **1.0** | 0 | 0 | 24 (today's), then the 1.5 bh burst |
| `shard` | the spray | 0 | 0 | 0 | 10 (today's) |
| `mine` | laid (E70) | 0 | 0 | 0 | 30 (today's; step 5 moves mines) |

**Gravity share** is a share of a launched fighter's 1,000. **Touch** is a body within the touch radius plus `bodyR` 40 of the shot's swept path.

**Why 3° for the bolt, not the directive's 4.** I worked through a seeker against a defender who dashes across its path with LT, using LT's real ramp (about 1,000 units a second on its first tick, flat out by tick 12):
- **At 3° a tick,** an LT dash held 15 ticks dodges a bolt if it begins 4 to 18 ticks before the bolt arrives. That's a window of about a quarter of a second. At 4° the window is 5 to 15 ticks, about a sixth of a second.
- **The window is the same at any range,** because what decides it is the last few ticks. The range only decides whether he has time to see it coming. From closer than about 1,000 units the bolt arrives inside a reaction time, so up close the guard is the answer.
- **Too early and the seeker corrects.** A dash begun 25 or more ticks out is followed and hit. So the dodge is a timed sidestep, not a guess.
- **Flying flat out across its path and staying gone** also beats it at any time, because a bolt (60 units a tick) is barely faster than LT flat out (58). That costs wind (`energy-stamina-body.md` §2) and gives up the spot.
- **A slip or a brawl step never dodges a bolt by itself.** The seeker turns back onto him. Against bolts the answer is the guard (E24) or a real sidestep.
- **3, not 4, because Orb has to win this by feel.** A sixth of a second is a parry window, and Orb hasn't got the hang of the struggle's timing yet. A quarter of a second still asks for timing, and it still leaves a bolt that hits anyone who doesn't move.

**Why 2° for the charged shot.** It's the heavy: 10 ki, worth a heavy, trade power 4. A wider turn makes it easier to sidestep: an LT dash held 15 ticks dodges it if begun 5 to 20 ticks before it arrives. In exchange, its miss craters the ground (§3). A big shot should be the readable one, and missing with it should still cost the world something.

**Why no drag on any kind.** Drag slows a shot below flight speed, so it stops closing the gap (pillar 3). It also makes the solved lead and the lob's arc inexact. The column is there for later kinds (thrown rocks, debris).

## 2. The rules every shot keeps

- **Aimed, always** (the directive's model): a shot leaves along the right stick's line. With the stick at rest it leaves on the solved lead for his current velocity, with the beam's 15° of help.
- **A seeker turns by at most its turn rate each tick,** after gravity and drag, and then moves. **It steers for the lead, not for where he is now** (re-ruled the same day on Simulation's build, §8): it aims at his place plus `leadShare` 0.7 of the lead his current velocity calls for.
- **One pass.** Once he falls behind the seeker (more than 90° off its heading), it stops seeking. It flies on along its line under its gravity and hits whatever it meets. **A dodged shot never comes back.**
- **Ground, water and standing buildings stop every shot,** seekers included. Cover is real: a ridge or the sea between them takes the shot. World's rule still says what a building takes.
- **In reach, the brawl's energy blows are blows** (E16's point-blank bolt, E35's blast). The switch doesn't touch them.

**Pillar 3: a shot that can miss still closes the gap.**
- **It always gets to him:** a seeker is faster than a fighter's free flight and keeps turning onto him until it passes, and a lob lands where he'd be from any range.
- **A miss is a near miss:** the seeker stays on him to the last ticks, so the shot visibly closes the gap, and the miss reads as the defender's move, not the game refusing.
- **A miss still lands somewhere:** it carries on to the ground, a building or a ridge behind him. A charged shot craters there, and a lob bursts where it falls.
- **Distance never blocks the drama, but it's no longer a guarantee.** That's the directive's "real gamble". The attacks that close the gap for certain are the snap, the long strike and LT, as S1 ruling 3 already said for beams.

## 3. The lob and the charged shot

**The lob: a real arc under a fighter's gravity.**
- **It's thrown on a solved arc that peaks 3 bh (225 units) above the higher of the two ends** and lands on the point he'd reach if he kept his velocity at the release. Gravity share 1.0, the same as a launched fighter: one gravity in the world.
- **Its flight is about 1.3 s on level ground,** longer when he's below the thrower. At a fighter's gravity, a 36-tick arc rises only 0.6 bh above the straight line, which isn't a lob. A lob that clears cover takes the time a real one takes.
- **E33's aim stands:** neutral lands on his course, and a lean toward or away moves the landing up to 4 bh.
- **E36's fighter variants become the apex,** within 1 bh either way (high and slow, low and quick), not 6 ticks either way.
- **E34's answers become movement:** a body that leaves the burst isn't hit. The burst's edge is worth half, so a late slip takes at most the edge. The guard and the shot that sets it off in flight are unchanged.
- **The cost:** a lob is slower to arrive than E30's 36 ticks. That's what makes it a skill shot over cover rather than a second seeker.

**The charged shot: a little gravity and a crater.**
- **Gravity share 0.15.** While it seeks, its turn rate absorbs it. After its pass it droops on its line. Fired down at a grounded target, a miss craters just behind him; fired level, it flies on and comes down on whatever stands in its way.
- **It craters where it meets the ground, hit or miss,** and where it hits a fighter within 1 bh of the ground (at his feet). Hitting a fighter in the air makes a burst, not a crater.
- **The crater's size is its energy's,** through the crater code that exists:
  - a full heavy blast makes E41's 2 bh;
  - a tapped one (0.4 of the damage) makes a smaller one, by the crater code's own law from energy to radius;
  - a Driver shot makes one by its level's `dmgMul`.
- No other kind craters. Bolts keep their scorch.

## 4. The E-rules under the switch (`energy-overhaul.md`)

- **E7, never out of range:** replaced by §2's pillar 3. The 45-tick arrival goes. Every shot still reaches him from any range in view and still closes the gap, but a timed move can beat it.
- **E20, the bolt:** 73 units a tick at level 0 (§9; it was 60), times the flight growth for each power level, seeking at 3° a tick, aimed along the stick or the solved lead.
- **E24, a bolt on a guard:** unchanged.
- **E30, E33, E34, E36, the lob:** as §3.
- **E41, the heavy blast:** one big seeker at 2° a tick, with gravity share 0.15, cratering where it meets the ground. Its worth, knock-back and trade power are unchanged.
- **E60, the energy grab's throw:** there's no thrown energy grab in the sim yet. When it's built, it follows §2 with its own turn rate.
- **E124 to E127, the Driver:** its shots are `charged`, with the same numbers, and the crater goes by its level.

## 5. The data (Simulation's file, so it's listed under NEEDS FROM EP)

`data/fight/shots.json`:
```json
"ballistic": {
  "enabled": false,
  "_note": "Game Design, docs/design/ballistic-shots.md (2026-11-28): brief 4 of the combat overhaul, steps 1 to 3. While enabled, every shot is a body: each tick gravity (a share of the launched fighter's 1,000), then drag (share of speed lost a second), then a seeker turns toward its target by at most turnDeg, then it moves; touch is a body within touchR + bodyR of the swept path. Off, shots travel as before",
  "seekEndsAtPass": true,
  "leadShare": 0.7,
  "stanceIntoFlatOut": false,
  "dodgeWindowPasses": false,
  "seekLife": "arrivalPlusLife",
  "stoppedByGround": true,
  "stoppedByWater": true,
  "lob": { "apexBh": 3, "apexAbove": "higherEnd" },
  "crater": { "kinds": ["charged"], "fullBh": 2, "byEnergy": true, "atFeetWithinBh": 1 },
  "kinds": {
    "bolt":    { "gravity": 0,    "drag": 0, "turnDeg": 3, "touchR": 14, "overFlat": 1.25 },
    "arc":     { "gravity": 0,    "drag": 0, "turnDeg": 3, "touchR": 20, "overFlat": 1.25 },
    "charged": { "gravity": 0.15, "drag": 0, "turnDeg": 2, "touchR": 30, "overFlat": 1.55 },
    "lob":     { "gravity": 1.0,  "drag": 0, "turnDeg": 0, "touchR": 24 },
    "shard":   { "gravity": 0,    "drag": 0, "turnDeg": 0, "touchR": 10 },
    "mine":    { "gravity": 0,    "drag": 0, "turnDeg": 0, "touchR": 30 }
  }
}
```
- `seekEndsAtPass`: a seeker stops turning once he is more than 90° off its heading.
- `leadShare` (§8): each tick a seeker steers for his place plus this share of the intercept lead for his current velocity. 0 is pure pursuit, 1 the full lead.
- `lob.apexBh`: the solved arc's peak above the higher end. The lob's burst stays E30's 1.5 bh.
- `crater.fullBh`: a full heavy blast's crater. `byEnergy` scales the others through the existing crater code.
- `touchR` repeats each kind's `r` so that the switch owns its numbers. Simulation may read `r` instead if they must stay equal.

## 6. Acceptance (Simulation's check, switch on unless it says off)

1. **Off:** the golden is unchanged.
2. **Seekers hit what doesn't dodge** (§9: "any speed" means up to flat out at his level): a bolt, an arc shot and a charged shot each hit a target that stands still or flies a straight line at any speed below the shot's, from 600 to 6,000 units: 10 of 10 each.
3. **The timed sidestep, from 2,400 units, with LT held 15 ticks** (restated in §8; the lines below are the first ruling):
   - **A bolt is dodged** when the dash begins 4 to 18 ticks before arrival: 10 of 10 at each tick. The window is at least 10 ticks wide and inside the last 25.
   - **A charged shot is dodged** when the dash begins 5 to 20 ticks before arrival: 10 of 10. The window is at least 14 ticks wide.
   - **Begun 25 or more ticks before arrival,** the dash is followed and the bolt hits.
   - **A slip or a brawl step alone** doesn't dodge a bolt.
4. **One pass:** in 200 dodged seekers, no hit after the pass.
5. **Cover:** no shot passes through ground or water (0 in a batch). A target behind a ridge or under the surface isn't hit through it.
6. **The lob:**
   - lands within its burst of a target that stands still or flies straight, from 600 to 6,000 units: 10 of 10;
   - peaks 3 bh above the higher end;
   - misses a target that turns or stops after the release and ends more than 2 bh off the solved point;
   - clears a 2 bh wall standing midway between them.
7. **The crater:**
   - every charged shot that meets the ground leaves a crater, hit or miss;
   - a full heavy blast's is 2 bh, and a tapped one's is smaller;
   - there's none from a hit on a fighter in the air, and none from any other kind.
8. **Determinism:** replays reproduce, with no new random draws.

**For QA's batch afterwards, against off on the same seeds:**
- match length stays in QA's band;
- the computer's energy hit rate by kind is reported;
- craters per minute at tiers 1 and 2 are reported (no fight levels the planet at low tiers).

## 7. Risks

- **The computer doesn't dodge by moving yet** (the stand-in's M3 on the beam trial says the same). Against it, every seeker in reach of its window lands unless it happens to be moving. It needs a timed LT sidestep at its level's rate. That's Encounter's, and it's asked of the EP; until then Orb's play page says so.
- **Bolts against a fighter fleeing flat out:** 60 against 58 units a tick, so a runner outpaces them, and at higher power levels by far. Brief 5's flee rules (F1 to F4) are what make running costly. Shots aren't meant to catch a runner.
- **The lob is slower than E30's 36 ticks.** If Orb finds it too slow in play, the lever is `lob.apexBh` (2 bh is about 1.1 s), never a gravity other than a fighter's.

## 8. Re-ruled on Simulation's build (2026-11-28, `docs/architecture/pending/ballistic-shots/`)

**What Simulation found** (27 of 31 rows passing):
- **Steering for his place now** gives the sidestep windows exactly, and slips never dodge (240 of 240 hit). But it misses straight flyers crossing at about half the shot's speed. It pulls off the lead's collision course and can't turn back at 2 to 3° a tick. That breaks row 2, and pillar 3 with it: a fighter could escape a seeker just by flying across it.
- **Steering for the full lead** hits every straight flyer. But a trial cut moved the bolt's window to about 2 to 14 ticks, and 12 of 240 slips dodged.

**Ruling A: steer for the lead, at `leadShare` 0.7.** Row 2 stands as written, and row 3 is restated as a late change of course.
- **Why the lead:** it's the directive's own model. A target that holds his course is hit; one that changes it after the shot leaves is missed. And a straight flyer can't escape a seeker by crossing it.
- **Why 0.7, not 1:** I worked it through with the same model as §1. Steering for 0.7 of the lead still hits every straight flyer I tried (a quarter to nine tenths of the shot's speed, crossing at 60°, 90° and 120°, from 1,200 to 4,800 units). It over-reacts a little less than the full lead to a short burst of speed. At 0.5, fast crossers at 120° escape again.
- **What the dodge becomes: change course in the shot's last 15 or so ticks,** by starting a dash or by stopping one.
  - An LT dash begun 4 to 15 ticks before arrival dodges a bolt.
  - A dash begun earlier that stops in those last ticks dodges too. The stop is the change of course.
  - A dash begun early and held is a straight flyer, and row 2 hits it.
  - That's one rule a player can feel: hold your line and it finds you; break it late and it misses.
- **Slips:** in the model, whether a slip dodges depends on how far it moves, not on the steering.
  - A 120-unit slip never dodges.
  - One of 150 to 160 units dodges in the last 4 to 7 ticks, whichever way the seeker steers.
  - **Accepted: at most 12 of 240 slips dodge a bolt, all in the last 6 ticks before arrival.** A frame-tight graze is honest movement, not a free dodge, and the guard stays the everyday answer to bolts.
  - **If slips dodge more,** `leadShare` comes down 0.1 at a time while row 2 still holds.
  - **If both can't hold, row 2 wins (pillar 3)** and the slip cap goes.

**Ruling B: accepted, the charged shot's 4 to 19.** It's the same 16 ticks, one earlier. The rows hold the window's width and place, not my estimated ends. Steering for the lead will move it again, and that's fine inside the restated row.

**Row 3, restated:** from 2,400 units, LT held 15 ticks:
- a bolt is dodged for every start in a run of at least 10 ticks inside the last 18 before arrival;
- a charged shot is dodged for every start in a run of at least 12 ticks inside the last 20;
- a dash begun earlier is dodged only if it stops inside those last ticks. Held to arrival, it's hit (row 2);
- slips: at most 12 of 240 dodge a bolt, all in the last 6 ticks.

## 9. The held dash and the runner (2026-11-28, Simulation's re-cut at `leadShare` 0.7: 28 of 30)

**What Simulation found:**
- **Passing:** row 2, fast crossers included. The bolt is dodged 4 to 15 ticks before arrival (a run of 12) and the charged shot 4 to 16 (a run of 13). Slips 0 of 240.
- **Failing, row 3's "held to arrival, it's hit":** a dash begun 19 to 30 ticks before a bolt arrives, and held, dodges it. LT flat out is 97% of a bolt's speed (58 against 60 units a tick), so crossing at 90° the bolt closes at about 843 units a second and runs out of life first. A charged shot's held dash begun 21 to 25 ticks out dodges too.
- **Simulation proposed:** a dash pressed before the shot leaves and held is a straight flyer; the charged shot hits it; a bolt doesn't catch a flat-out flyer.
- **The EP's concern** is Orb's flee note ("a lot of room... for a player to simply flee combat constantly"). A bolt that a flat-out flyer always outruns is the same hole.

**Ruling: the charged shot, as Simulation proposes. The bolt, no: brief 4 changes instead.**

1. **The charged shot: Simulation's restatement is accepted.**
   - A dash pressed before it leaves and held is a straight flyer, and it's hit (it's aimed on the lead, at 1.5 times flat out).
   - A dash begun after it leaves dodges it.
   - That's the role §1 gave it: the heavy is the readable shot you sidestep, and its miss craters.
2. **The bolt flies at 73 units a tick at level 0 (it was 60),** 1.25 times LT flat out. The `arc` kind goes to 73 too: every seeker outpaces flat-out flight.
   - **Same model, with the shot's life added:**
     - **A held dash** is now caught unless it begins in the last 11 or so ticks before arrival, which is the late change of course.
     - **The LT window** is 5 to 14 ticks from 2,400 (a run of 10) and 4 to 13 from 1,200. That's still inside row 3 as restated in §8.
     - **A runner flying straight away** is caught from up to about 1,600 units back, beyond the mid band's edge (937), before the bolt's 120-tick life runs out.
   - **Why speed, not life:** with a 3% edge, a longer life only makes a slow tail chase, which reads like the old homing. A 25% edge makes the bolt catch a held course in a few ticks, and the dodge stays a late change of course.
   - **The cost:** a bolt arrives sooner (from 2,400, in 33 ticks instead of 40), so it's a little harder to react to from close range. Up close, the guard was already the answer (E24).
3. **Shots keep pace with power levels: `speedByLevel`.**
   - A shot's speed is its kind's speed times the flight growth (`power.json` `flight.growth`, 2.305) for each level of its shooter, the same factor flat-out flight grows by.
   - With the power model on (main since A1), flat out at level 1 is about 8,070 units a second. Without this, at level 1 and up every shot, the charged shot included, is outrun by a flat-out flyer.
   - **Power has weight both ways:** against an equal rival, a bolt always outpaces his flight by 25%; against a stronger rival, a weaker fighter's bolts can be outrun.
   - Turn rates stay in degrees a tick. The turning circle grows with the speed, so the dodge windows in ticks stay about the same at proportionally larger ranges.
   - Lobs aren't touched: their speed comes from the solved arc. Mines and shards aren't touched.

**Does brief 5 close the runner's hole on its own? No. Brief 4 and brief 5 close it together.**
- **F1 (wind):** flat-out flight costs wind within 60 bh of a rival in any direction, and at any distance while opening the gap. LT empties a full meter in about 17 s, and winded flight is 20% slower (2,800 units a second). So even at 60 a bolt-proof run lasted at most about 17 s, and that's too long.
- **F4 (a turned back is open):** after 90 ticks of opening the gap, the next blow or shot that reaches him can't be guarded. That only bites if shots reach him. With bolts at 73 times his level's growth, the cheapest shot in the game reaches a runner who holds his course, and F4 makes it unguardable.
- **Together:** running costs wind (F1) and energy regen (F3), and it takes unguarded chip damage in the back (F4 plus a bolt that catches him). That's Orb's flee note answered without a cap.
- **What still escapes a bolt:** a late change of course (row 3), cover (§2), and a stronger fighter's flight.

**Row 2 restated:** "any speed below the shot's" becomes **any speed up to flat out at his level.** A fighter can't fly faster, and a 90% crosser that's moving away outlives a bolt's 120 ticks, which is the runner case above, not a dodge.

**Row 3's held-dash line restated:**
- **the bolt:** a dash begun more than 12 ticks before arrival and held to arrival is hit, from 1,200 and from 2,400;
- **the charged shot:** a dash pressed before it leaves and held is hit, and one begun after it leaves may dodge.

**New rows:**
- **The runner:** a fighter flying flat out straight away from 900 units back is caught by a bolt, 10 of 10. Crossing at 90° from 2,400, a flat-out flyer who held his course from before the fire is hit, 10 of 10.
- **By level:** at levels 0, 1 and 2, the same two rows pass with both fighters at that level.
- *(§10 replaces `speedByLevel` and the per-kind `speed` 73 with `overFlat`, and adds `stanceIntoFlatOut` and `dodgeWindowPasses`.)*

## 10. Two rules outside the patch (2026-11-28, the stand-in's `docs/ep/reviews/ballistic-shots-check.md`; landed off in 622f7c09)

**B1. The runner still outran every bolt.** LT held with the stick away is the Escape stance (`act.gd` 77 to 81), which flies 1.35 times (`fighter.gd` 626), and the factor carries into flat out (`power.gd` 247 to 250). A real runner flies 4,725 units a second at level 0 (the Rival 4,489) against the bolt's 4,380, at every level. My sums in §9 used 3,500.

**Ruling B1: (a), in this form.** Under the switch, **flat out is the level's top speed for every stance:** the stance factor doesn't carry into flat out (`stanceIntoFlatOut` false).
- **What it does:** LT plus away flies 3,500 × the flight growth per level × the fighter's own `spd`, like LT in any other direction. The Escape stance's 1.35 stays on close flight. With LT's dash on at any range, flat out is what LT flies, so in practice the stance's speed edge goes while LT is held.
- **Why (a) and not (b):** seekers at 98 a tick would narrow every dodge window. The real dodge is up or down at 0.85 (below), so they'd become a parry, and Orb dodges "usually up". Running away is fleeing, and brief 5 makes fleeing cost. A stance that turns fleeing bolt-proof is the hole Orb named. The Escape stance stays what the director reads at an exchange's start (the pursuit templates), and pillar 3 calls it "a real gamble", which a speed edge over every shot isn't.
- **Not (c):** a runner outrunning every bolt is the flee hole, at every level.
- **Brief 5 inherits it** when the `flee` switch lands.

**Held by rule, not by hand: `overFlat`.** A seeker's speed is a share of its shooter's own flat out: his level, his `spd`, plain stance, and the setup's flat-out slider included. This replaces `speedByLevel` and the per-kind `speed` 73.
- **bolt and arc 1.25, charged 1.55.** That's 72.9 and 90.4 units a tick at level 0, today's numbers.
- If Orb's page moves flat out, the shots move with it.
- **E26's per-fighter bolt speed** ("within 20% either way") varies this share, held within 1.15 to 1.35, so every fighter's bolt outpaces an equal rival's flat out.
- **Unequal levels: power has weight.** A stronger fighter can outfly a weaker one's bolts, and a stronger shooter's bolts catch a weaker runner. That's accepted and reported, not a fault.

**B2. The dodge window still passed shots.** Any LT tap in the last 12 ticks made any shot pass without moving (`blast.gd` 403; set by the press at `act.gd` 66 and by the brawl's slip at `brawl.gd` 2606). The check's "slips 0 of 240" moved the target by script, so the window never ran.

**Ruling B2: no. Under the switch, the dodge window doesn't pass shots** (`dodgeWindowPasses` false).
- A shot that touches a body hits it, whatever was pressed. A dodge beats a shot only by where it moves the body. That's "touch is damage" and the beam trial's "no tap window", and it's the directive's first complaint: "a dodge that costs nothing".
- It covers bolts, the charged shot and lobs (E34's slip becomes movement, as §3 already says).
- **Unchanged:** the perfect block (a guard press), the bury's rules, and the dodge window's other readers (the Dodge stance at an exchange's start).
- **"DODGED"** is said only when a shot passes without touching, as in the beam trial.
- **The risk:** the computer's dodge taps stop passing shots too. Its timed LT sidestep (§7) matters more now.

**What the real dodge feels like** (same model as §1 to §9, with real vertical flight, which is 0.85 of top (`fighter.gd` 749), from 2,400):
- **A bolt:**
  - LT plus up begun 7 to 13 ticks before arrival and held dodges it.
  - An LT of about 15 ticks begun anywhere from 16 to 30 ticks out also dodges it, because letting go is a late change of course.
  - **In words: dash when you see it, and let go or break off before it lands.** Holding a straight line to the end is what gets hit.
- **The charged shot:** LT plus up begun 6 to 15 ticks before arrival dodges it, and so does any held dash begun after it leaves (§9).
- **Turn rates stay** (3° and 2°). At 2.5° the bolt's held window widens to 6 to 15, but slips begin to graze through at close range (1 of 9 from 600). That's the free dodge again, through the back door.

**Rows (replacing §9's runner and by-level rows; levels run 0 to 1, so "level 2" is gone):**
1. **The real runner:** real LT plus away (the Escape stance), flat out straight away from 900 units back, is caught by a bolt 10 of 10 at levels 0, 0.5 and 1, both fighters at that level, for each pair of fighters on the roster.
2. **Unequal levels:** shooter at 1 and runner at 0, caught 10 of 10. Shooter at 0 and runner at 1, reported, with no band.
3. **The real sidestep:** real LT plus up held 15 ticks, from 2,400:
   - a bolt is dodged for every start in a run of at least 6 ticks inside the last 15 before arrival;
   - the charged shot, a run of at least 8 inside the last 18;
   - the full map of which starts dodge is reported for Orb's play page.
4. **The dodge window:** an LT tap 0 to 12 ticks before a shot touches, with the body scripted not to move, is hit, 10 of 10 per kind. A real slip (the brawl's slip and LT's tap) against a bolt from 1,200 and 2,400: at most 12 of 240 dodge, all in the last 6 ticks (§8).
5. **`overFlat` holds the margin:** at levels 0, 0.5 and 1, and with flat out at 3,500 and 7,000 on the setup's slider, every fighter's bolt is at least 1.15 times an equal rival's flat out.

**A seeker's life: its arrival plus 120 ticks** (`seekLife` `"arrivalPlusLife"`; Simulation's reading of E7, confirmed the same day).
- **The rule:** a seeker lives its solved flight time at the fire (the lead's intercept time, or the straight distance over its speed when there's no intercept), plus its kind's `lifeTicks` (120). The shard keeps its flat 24. A lob ends when it lands.
- **Why not a flat 120:** a flat life is a range limit. At level 0 a bolt would die 8,760 units out, and a shot that fizzles before it reaches him is the range check pillar 3 forbids. §4 restated E7 as "every shot still reaches him from any range in view", and this is what keeps it true.
- **What it changes:** a bolt fired at a runner from 900 back lives about 132 ticks, not §9's 120. So it now catches a straight-away runner from up to about 2,200 units back, not 1,600. After its pass a missed shot flies on along its line for the rest of its life, and that's where it lands (§2).
- **The state stays bounded:** the shot cap (32) is unchanged, and a shot's life is fixed at the fire.
- **New row:** a bolt and a charged shot fired at a still target from 20,000 units reach him, 10 of 10 (no fizzle short).

## 11. The real slip, and forms at the top tier (2026-11-28, Simulation's §10 follow-up: 49 of 51, every new row through the real input path)

**Passing:** the real runner is caught 10 of 10 at three levels for all four pairs. The real sidestep dodges a bolt 1 to 15 ticks out and a charged shot 1 to 20. The dodge window no longer passes shots.

**A. A real slip goes much further than §8 modelled.**
- A real LT tap of 2 or 4 ticks carries him 328 to 416 units (4.4 to 5.6 bh), not 1.5 bh: the dash while it's held, then the slip's ease and coast.
- So 64 of 188 real slips dodge a bolt, all 1 to 9 ticks out.
- Nothing holds a tap to `power.json` `slipMaxBh` today.

**Ruling A: accept the slip as a real dodge, and restate §8's cap.** Don't hold it to `slipMaxBh` for the shots' sake.
- **Why:** §8's cap was against a dodge that costs nothing. A tap that carries him 5 bh is honest movement, timed inside the last 10 ticks. That's "change course late", the rule every shot already keeps.
- **The slip's distance is the slip's feel across the whole game** (the brawl, movement, the brake ruled on 2026-11-09). Shrinking it to tune bolts would change a control Orb has played and kept. If its distance ever needs a cap, that's a feel decision with its own clip.
- **The guard stays the everyday answer:** a slip dodges only inside about a sixth of a second before the hit, and a slip that doesn't move dodges nothing (§10, B2).
- **§8's slip line, restated:** a real slip dodges a bolt only when begun 1 to 10 ticks before arrival. None begun earlier dodges. A tap with the body held still never dodges.
- **The row:** that line over 188 or more real slips from 1,200 and 2,400, plus the charged shot's slip map, reported.
- **For Orb's play page:** "tap LT just before it lands, or dash with room to spare."

**B. At the top tier, forms split equal-level flat outs.**
- At level 1, the Protagonist's form flies 8,713 against the level's 8,068, and the Rival's 7,664.
- So the Rival's bolt is only 1.10 of her flight, against the 1.15 asked. It holds at levels 0 and 0.53.

**Ruling B: accept it as a top-tier exception. `overFlat` stays a share of the shooter's own flat out, forms included, as built.**
- **Why:** the outcome row passes. The real runner is caught 10 of 10 at every level for every pair.
- The margin row was there to protect that outcome, not as a goal of its own. A form's speed is that fighter's identity, and power having weight includes the shape of a form.
- Raising every share to 1.31 would narrow every dodge window to cover one pairing at one tier. Taking forms out of the share would make a form's speed count against its own shots' standing.
- **Row 5, restated:** every fighter's bolt is at least 1.15 times an equal rival's flat out at levels 0 and 0.5, and at least 1.05 at the top tier with forms. **The real runner row (§10, row 1) is what binds.**

**Correction to B (the same day, from Simulation):** the top tier's gap wasn't forms. It was a leak in Simulation's own B1 rule: `SimKick._kept` held the traversal share against a base that still carried the stance factor, which added 8%. It's fixed in the s10 re-cut (53 of 53), and every bolt is now at least 1.188 times an equal rival's flat out at every tier.
- **The top-tier exception is dropped.** Row 5 is again at least 1.15 at every tier. A looser line at the top would only hide the next leak like this one.
- Ruling B's reasoning (forms are identity; the runner row binds) stands, if a real form ever does narrow it.
- Slips: 64 of 188 dodge a bolt, all 1 to 9 ticks out, inside the restated line.

## The lob and a tower (2026-12-02, the EP's question)

**Ruling: the lob stays at 3 bh above the higher end. A tower is cover.**
- **The lob is a skill shot over low cover** (§3). It clears houses and walls. A tower is high cover and takes it, as a ridge does (§2: "cover is real").
- **The cover doesn't last.** The lob bursts on the tower (`structures: true`), and enough of them bring it down. Hiding behind a city's tallest building costs the city that building. That's pillar 4, and it's the landscape answering back (pillar 6). For the villain it's menace.
- **Not a peak that clears the tallest building:** over a city tower, the solved arc would rise many body heights and take seconds to land. That makes the lob both slower and certain, so a skill shot over cover becomes a sure hit over anything. It would also take the city out of ranged play.
- **The attacker's answers to a fighter behind a tower** are what they always were: fly round or over it, close in, or blast the tower down.
- **Re-ruled the same day (Simulation's check, `docs/sim/pending/lob-buildings/`): the lob rises over the roofs between, and towers still stop it.** Every building near the fight line is 3 bh or taller, so from the ground the lob cleared no house at all (0 of 33 sites). The ruling above assumed low cover it could clear, and there isn't any.
  - **The peak is the higher of:** 3 bh above the higher end, as now, and **1 bh over the highest roof between the fighters that's no taller than the tower line.** On open ground nothing changes.
  - **The tower line: 10 bh** (`b.h <= 750` units on the building's own height, with a small tolerance; landmark houses count as houses). It was 8 (G) until World's count: there's no gap, and houses and towers overlap from 7 to 10 bh. At 8, 63 of 2,595 houses on planet 7 would still stop a lob. At 10, none do, and the lob clears 42 of 770 towers. The median tower is 17.5 bh, so most of the city still stops it. Anything taller stops the lob, as ruled above, and takes the burst. A flight over a roof at the tower line takes 1.87 times as long as on open ground (Simulation's measure; both legs scale with the rise from chest height). At real sites the median is 1.57 times and the longest 1.77.
  - **Not a higher `apexBh` everywhere:** that slows every lob, open ground included, to fix the ones over houses.
  - **The cost is honest:** a lob over a house flies higher and takes longer (about 1.6 times at an 8 bh roof). That's a lob, and it's still the skill shot over cover.
  - **As built (Simulation, 2026-12-02): C.** "1 bh over the roof" has to mean over every roof's edge, not its top: houses fill most of the gap, so an arc peaking 1 bh over the roof's middle is still climbing at the near wall (0 of 13 sites landed). So:
    - the arc passes 1 bh over every roof between;
    - **its peak never rises above the tower line + `overRoofBh`, 11 bh above the ground.**
    - Without the cap, a house beside the thrower makes a mortar (31 bh up, 4.3 s in the air). With it, **a house too close to the thrower stays cover,** which is what a wall you're pressed against should be.
    - Flight is about 1.54 times median, 1.59 longest.
  - **Rows:**
    - from the ground, a lob lands at every site where an arc 1 bh over every roof fits under 11 bh (all of them), and the share of all sites is reported;
    - no lob passes a building over the tower line (0 cases);
    - flight time reported, median and longest.
  - Simulation builds it behind `ballistic_shots`.
