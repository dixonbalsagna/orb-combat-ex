# The gauntlet's first read: what to expect, the targets, and the levers

Owner: Game Design. 2026-11-07, on Tools' gauntlet of the morning build (`docs/tools/morning-1107-gauntlet.txt`, 10 matches a cell, seed 1). **The right stick is Orb's own scheme,** so stick-only losing is the first thing to fix. Ten matches give about ±30 points at 50%, so every verdict below is read again at 40 a cell.

## 1. Time without control: what it measures, and what to expect

The gauntlet counts a tick as "without control" when the pad's fighter is `locked`, launched, down, stunned or embedded. **A fighter in a brawl is `locked` too,** and in a brawl every press is a blow and the left stick moves the pair. So the 47 to 58 s a minute (80 to 96% of every match) is mostly brawl, and the brawl is meant to fill half the fight. The column has to be split before it can be judged.

| Share of fight time | Expected | Why |
| :--- | :--- | :--- |
| **In a brawl** (in control: each press a blow) | **45 to 60%** for a pressing pad. The computer against itself is 30 to 50% | `melee-press-feel.md` §9e. It's the core |
| **Locked by the director** (planned exchange beats, a launch's flight, a break's set piece, a finisher) | **At most 15%** (9 s a minute) | The director choreographs these, and they're the show. Past 15%, the player is watching more than playing |
| **Taken out by being hit** (stunned, reeling, down, launched, embedded) | **At most 15% in an even fight.** More for the side that's losing, which is fair | It's the price of being hit, so it rises and falls with the fight |
| **So truly without control** | **At most 30% (18 s a minute) in an even fight** | The last two rows together |

**Tools** splits the column into those three, using the brawl's own flag, the exchange's branch and the fighter's state. Until then the column can't pass or fail.

## 2. Target win rates, by pad and level

| Pad | Easy | Medium | Hard | Today (n 10) | Source |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Orb's scheme** (thumb-paced flicks, the left hand guarding; §5) **leads** | at least 70% | 35 to 60% | at most 20% | 0 / 0 / 0 | §5: a newcomer beats easy (`modes.md`), and guarding is more than mashing |
| **Masher** (X every 8) | at least 60% | 35 to 50% | at most 10% | 90 / 50 / 0 | `balance-targets.md`, `agency-pass.md` |
| **Timing** (stands in for a skilled player) | at least 90% | 70 to 90% | 40 to 60% | 0 / 0 / 0 | `agency-pass.md` §3 |
| **Stick-only** | within 10 points of the masher, and no higher | the same | at most 10% | 20 / 0 / 0 | `stick-lands.md` |
| **Circle-first** (LT + stick + a face button) | at least 60% | 35 to 50%, inside the masher's band | at most 10% | 100 / 80 / 0 | Flight strikes' dominance check (`playable-build.md` §1) |
| **Beam-first** | at least 50% | 15 to 35% | at most 10% | 70 / 10 / 0 | New: beams are answerable, so beam spam sits under the masher |

- **Hard at 0% is right for every one-note pad.** The hard computer should beat a script that does one thing. Only the timing pad, which reads, has to reach it.
- **Circle-first at 80% on medium is over its band.** It's today's LT + X and LT + Y, which flight strikes replace. Read it again with `flightStrikes` on. If it's still over, the flight strikes' own lever applies (`kiMul` 1.5 to 1.75).

## 3. The levers

**First, two arms that don't yet test what they claim to (Tools).**
- **Timing.** It presses LB as his blow starts to wind up, and lets go after 10 ticks. A medium winds up for 12 ticks and B for 28, so it's never guarding at contact, and its press is never inside the perfect block's 8 or 10 ticks. It never blocks anything. **The arm needs to press LB 4 to 6 ticks before contact, hold it through, then press X inside the riposte window.** Its 0% says nothing about the game until then.
- **Stick-only.** It never holds a charge. Orb's scheme is a flick for the quick strike and a hold for the charged one, and a level-3 hold is what sets up the send. **Add a hold when he's staggered or open.** Keep today's flick-only arm as a row of its own.

**Stick-only, in order (Encounter, then Controls):**
1. **A landed flick counts 1.5 run points** (`stick.json` `flickRun`). It was ruled on 2026-11-02 in `stick-lands.md` but never given a page row, so it's off in the morning build. It's what decides trade breaks: against easy, at 1 point the stick lost all 48, and at 1.5 it won 32 of 45. Without run, the stick never closes, so it never earns the set-ups that lead to a finisher. *Encounter sets the points to 1.5, and Tools adds the row.*
2. **"One stun a string" isn't a refusal.** It limits a stun, never a hit. But it sends `press_refused stun_limit`, which is 42 to 64% of stick-only's "refusals" (7,158 of 11,185 on medium). The hit landed, so the player mustn't be knocked or told "refused". *Encounter cues it as a hit with no stun. Controls makes sure no haptic knock fires for it.* Then the silent reason "0" (1,109 on medium) needs a name, or it's a press with no answer.
3. **The steal** (`stick.json` `steal`, built and off), if stick-only is still under the masher's band after lever 1. It rewards reading a flurry, and it was approved for a QA run on 2026-11-01. *Encounter's switch. QA reads it against the "no higher than the masher" ceiling.*

**Timing, in order, once the arm is fixed:**
1. **The anti-mash lockout only follows a missed perfect press** (Controls, `timing.json` `perfectBlock.antiMashLockout` 20). Today any guard press starts 20 ticks in which a fresh press can't be perfect, so a player who reads two blows of a flurry correctly is locked out of the second. Mash still pays nothing, because every whiff starts the lockout. Soft costs over hard stops.
2. **A riposte builds the run** (Encounter): 2 points, so a read wins the next trade break the way a flurry does. Today a perfect block clears his run but gives the blocker none, so the timed player has to win the trade from zero.
3. **The computer gives something to read** (Encounter): at medium and hard, at least 25% of its brawl blows are wound up (Y or B), each with a tell. Lights land 2 ticks after the press, and no one times those. If the computer only streams lights, the timing pad has nothing to read and is only guarding.

## 4. Read next

Tools re-runs the grid at 40 a cell with the two arms fixed, the no-control column split, and `flickRun` 1.5 on as its own scheme. Then each lever goes on one at a time, as its own scheme against the shipped rules.

## 5. Orb's scheme leads the next build (2026-11-07, `docs/tools/gauntlet-orbs-scheme-e80b8e3d.md`)

Tools' arm plays the way Orb's hands do: a right-stick flick every 30 to 48 ticks, and LB on every wind-up of the rival's. **It loses all 30 matches, easy included.** It lands a third of stick-only's blows and takes as many. Per press it lands about as often as stick-only. It just presses a quarter as often, and nothing it lands builds toward a finisher.

### Its targets

| The arm | Easy | Medium | Hard |
| :--- | :--- | :--- | :--- |
| **As built, once its guard is fixed** (flicks and the guard only) | at least 70% | 35 to 60% | at most 20% |
| **With a hold on an opening** (Orb's charge, the level-3 send) | at least 85% | 50 to 75% | 15 to 35% |

- **Why higher than the masher.** It guards, and guarding is more than mashing. A newcomer has to beat easy within three tries (`modes.md`), and this arm is the floor for anyone holding a pad Orb's way.
- **Why under the timing pad.** It guards every wind-up, needed or not, and reads nothing.
- **The ceiling** is the stick's rule from `stick-lands.md`, applied to spam: the flick-only arm (stick-only) never beats the masher by more than 10 points. Orb's scheme may, because it guards.

### First, the arm's guard has the timing pad's fault (Tools)

LB is held for 10 ticks from the start of a wind-up. A medium winds up for 12 ticks and B for 28, so the guard is down before most blows land. **Hold LB from the wind-up until contact.** Then add the hold on an opening as a second row.

### Encounter's rulings: the stand-in's four levers, from Orb's "each press is a blow" (re-ruled the same day)

**1. A flick that can't start now is held, and it becomes his first blow out.** It no longer expires after 9 ticks.

| Why it can't start | What happens to the flick |
| :--- | :--- |
| **Stunned or reeling**, or **in a planned exchange** with no window of his open | **Held, the newest only, until his first free tick,** up to 90 ticks (`pendFollow.maxTicks`, as a swept hold already waits). Then it goes, its direction read relative to the rival at that tick. Past 90 ticks it's refused, with a word |
| **Launched, knocked down or dropped** (recovering) | **Held too, but it must be at most 20 ticks old when he's free,** the face queue's 20. So a press as he recovers is his first blow out, and one made early in the flight doesn't fire seconds later. Older than that, it's refused with "Recovering" |
| **A set piece** (a break shot, a finisher, the KO, a struggle's walk-in) | **Not held.** Those are the show, and a blow out of one would be stale. Refused at once, with a word |

- **Why:** Orb presses about once every 45 ticks, and the director holds a fighter for much of a minute. A press dropped after 9 ticks with no word (`stick/0`, the largest reason at every level) did nothing. That breaks "each press is a blow" and the rule that a press waits for the blow in hand (`press-decides.md`).
- **Told at once:** a held flick is acknowledged quietly, with no knock, and the blow itself is its answer. Only a final refusal knocks.
- **Lever:** if Orb's next files show held flicks firing when they're no longer wanted, 90 drops to 45 ticks. The 20 for recovering stays the face queue's.

**2. A planned exchange folds the flick into its next beat, and that honours it.** `stick_refused answered` goes away.

| When the flick meets a planned exchange | What it becomes |
| :--- | :--- |
| **His request started it** (he's its attacker). *(2026-12-13: a flick only. A hold still held is a charge, and no exchange starts: `rulings-2026-12-13.md` §7)* | **Its first strike,** played with the flick's direction piece where the template allows. The rival's dodge, parry or counter is the fight, which the player can see, as with a guard |
| **The exchange is running, and a window of his is open** (a parry, a chain, a riposte) | **His press for that window,** as any blow's press is. What the window gives is the answer |
| **The exchange is running, and no window is open** | **Held,** by ruling 1, to his first free tick |

All three count as honoured, with no refusal cue and no knock. In a window a flick counts as one press, as a button's does, with the same timing and anti-mash rules, so parrying with the stick is no easier than with a button.

**3. A word for every refusal, and each press told once.**
- **`stick/0` and its numbered siblings go.** A held flick too old after a knock-back says **"Recovering"**. A set piece's refusal gets a word of UI's choosing. A press nobody is told about is a fault.
- **`press_refused y` and `stick_refused refused`** come in equal numbers in every cell. They're one event told twice. The stick's own cue owns a stick press.

**4. If the arm still loses on easy, read easy against a guard.** Once the arm's guard is fixed and levers 1 to 3 are on, a player who guards every wind-up must not lose to easy. **Encounter reads** easy's blows against the guarding arm: how many are B into a guard, and how many of the guarder's staggers follow from them, because any heavy on a guard staggers the blocker.
- **The lever is easy's B into a held guard,** at half its rate. Easy then backs off and tries again rather than breaking a guard.
- **It isn't less aggression overall.** Easy still has to attack, or a newcomer has nothing to hit back.
- Medium and hard keep breaking guards. That's what stops turtling.

### Levers for Orb's scheme, in order

1. **`flickRun` 1.5** (§3, stick-only's lever 1). Without run the flicks never close, and nothing builds to a finisher.
2. **The hold** (ruling 1).
3. **The fold and the words** (rulings 2 and 3). These change the count and the feel more than the wins, so they're read with levers 1 and 2 on.
4. **Easy against a guard** (ruling 4), only if easy is still lost.

**Read next:** Tools re-runs Orb's scheme first, at 40 a cell: the guard fixed, then each lever as its own scheme, then the arm with holds.

## 6. Easy against Orb's scheme: easy matches your pace (2026-11-08, Encounter's control audit)

**What Encounter found** (build 2's page, the energy model on): Orb's-scheme pad loses 6 of 6 to easy.
- It takes 171 hits a minute. Easy's lights are 148 of them and about 83% of the damage: flurry lights every 12 ticks with no wind-up, so the held guard blocks 0.8 a minute.
- Ruling 4's lever (easy's B into a guard) can't move it, at 2.8 heavies a minute.
- Easy at Saturday's pace (`tapGap` 24 to 30) wins it 5 of 6 for the pad, with hits taken down to 89 a minute.

**Ruling: easy matches the player's own pace** (Encounter's second option), behind a switch. Medium and hard are unchanged.

| | Rule |
| :--- | :--- |
| **Easy's gap between blows** | **Never shorter than his recent gap between attack presses,** with a **floor of 12** and a **ceiling of 30** ticks. The recent gap is the median of his last 3 s of attack presses (face buttons and stick strikes; guards don't count) |
| **The floor** | A masher still meets easy's 12-tick strings, as today. The masher's band against easy (at least 60%) is unchanged |
| **The ceiling** | A player who barely presses, or only guards, still meets a string every 30 ticks, so easy never goes passive, and a pad that's put down is still the idle rule's to end |
| **Without a human** (computer against computer, QA's batches) | Easy uses the middle of the old range, 27 |

- **Why the pace and not a flat 24 to 30:** it's what Orb asked for at 21:52, "adaptive to what the player is trying to do". A newcomer meets their own rhythm, and a masher meets mashing.
- **Why not "unfair" or rubber-banding:** it changes when easy throws, never what its blows are worth, its stats or its reads. The AI still plays by the same rules (`modes.md`).
- **The bands it answers to:** Orb's scheme at least 70% on easy (§5), the masher at least 60%, and a newcomer beating easy within three tries. Read at 40 a cell.
- **Data:** `ai.json` easy `brawl.paceMatch: { "enabled": false, "floor": 12, "ceiling": 30, "windowSec": 3, "noHuman": 27 }`.

## 7. Hit-stop's share: yes, it comes down

**Measured:** freeze is 16 to 27% of a match.
- `data/fight/hitstop.json`, with its 18% budget, is **off.** So it's the brawl's own table (light 2, medium 2, heavy 6) with no budget.
- With 171 hits a minute, easy's 2-tick lights alone are about 8 s a minute frozen.
- Orb's 21:52 "weren't in control of our fighter" and Sunday's "charge attacks interrupted arbitrarily" both point at time held still.

| | Ruling |
| :--- | :--- |
| **The target** | **At most 15% of a match frozen, on average,** with a player in it |
| **The ceiling** | **The 18% budget in any rolling 10 s applies to whichever table is live,** the brawl's included (`rulings-2026-10-22.md` 5b). Over it, every stop under a decisive blow is ×0.75, rounded, **at least 1** (a light's 2 goes to 1; the floor was 2, which left lights uncut). Stutter is still capped at 40% in any 10 s |
| **Never cut** | Decisive blows, the KO, and a launch's held moment (`slam-and-pace.md`) |
| **Order of levers** | 1. Easy's pace (§6), which roughly halves the hits taken. 2. The budget on the brawl's table. 3. Only then, the flurry light's own stop from 2 to 1 |

**The budget's numbers (2026-11-09, on Simulation's `hitstop-any` park):** `budget.share` **0.12**, `cutMul` **0.7**, and **`heavy` joins `neverCut`.**
- **Why the park barely moved the share** (20.3% to 19.6% on the default arena, 16.6% to 16.3% on planet 7):
  - The budget only bit above 18%, which is over the 15% target.
  - More importantly, **the brawl's stops are mostly 2 ticks** (light 2, medium 2), and ×0.75 rounds back to 2 (`jround(1.5)` is 2), so most frozen ticks were never cut at all.
- **The fix:**
  - **At 0.12** the budget sits 3 points under the target, so it pulls the average below 15%, with room for the decisive blows, KOs and launches that are never cut.
  - **At ×0.7,** a 2-tick light or medium becomes 1 while over budget. That's the bulk of the frozen time.
  - **Heavies keep their whole 6** (the weight of the big blows, the thing Orb could barely feel), so the cut lands on the volume of light hits, the "every hit seems to interrupt".
- **Expected:** under 15% on both arenas. QA reads the mean and the worst 10 s on the park's 8 seeds. **Lever,** if it's still over: share 0.10. If light hits stop reading as hits in Orb's play: share back toward 0.15, never `cutMul` above 0.74, because that rounds the 2 back again.

## 8. The planned dodge set piece against easy (for the record)

Easy's evasive stance plays the planned dodge set piece for 2 to 3 s a minute. **That's inside §1's limit for time locked by the director** (at most 15%, 9 s a minute), so no new cap. The fix for being carried round is already ruled (`beams-third-play.md`: you only go round after him if you're still pressing toward him). **QA found it was never built (2026-11-08):** the rush in `exchange.gd` (lines 448 and 548) carries the player round unconditionally in build 2. **It goes before `paceMatch`.** It's a small condition on the rush, and it's Orb's own complaint (16 of 31 side swaps on 11-06), so the 15% reading only holds once it's in. If Orb still feels it, easy's evasive stance plays the set piece only against a medium or heavier press, not a light.

**Two confirmations on Simulation's build (2026-11-09):**
1. **Yes:** blows named launch (the close, a medium sold to a dazed fighter, a level-3 stick charge) and named heavies are never cut, and chain links and opener atoms inside a heavy exchange are cut as lights. That's what was meant: the cut falls on the volume of small hits, never on the big beats.
2. **Hit-stop by weight follows the same two numbers** (0.12 and ×0.7), since the target is the match's, not the table's. **But its own never-cut list takes the same weights as `budgetAny`:** heavy, launch and launch_full as well as decisive and KO. So its over-budget table is **2, 2, 4, 8, 12, 14** (light_mash, light, medium, heavy, launch, launch_full), not 2, 2, 4, 6, 8, 10. One weight keeps one feel whichever table is live.

## 9. Which pad the level bands are for (2026-11-21, Encounter's `pending/x06-bands/`, QA's `readings/x06-orbs-scheme-win-rates.md`)

**(a), with a floor.**
- **The bands (Easy 60 to 80, Medium 35 to 55, Hard 10 to 30) are for a player using the whole kit of Orb's scheme:** stick strikes with holds, the guard, beams and the face buttons. That full-kit pad is the yardstick, so **Encounter's candidate is accepted:** Medium matches pace as Easy does, and answers full charges as Hard does. It brings the charge pad to 47%.
- **One-note pads (strike-only, the X masher, beams only, B charge only) get their own rows:**
  - **at Medium none is below 20%,** so a newcomer who presses one thing isn't hopeless;
  - **none is above the full-kit band's top (55%),** so no single button is the best way to play. **The B-charge-only pad's 60 of 60 at Medium is an exploit,** and the candidate's answer to full charges has to bring it under 55%.
  - Stick-only stays within 10 points of the masher (`stick-lands.md`).
- **If strike-only is still under 20% at Medium with the candidate on, its lever is outside the levels and in the stick's own data** (Encounter, with Combat), not in damage or hit-stun across the board (Simulation). `flickRun` 1.5 is already on, so in order:
  1. the steal (`stick.json` `steal`);
  2. the quick flick at range from a light's 8.6 toward 1.5 lights (my stick-at-range lever).
- **QA re-reads all five pads at 40 a cell** with the candidate on.

**The charge exploit (2026-11-21, Encounter's read):** a pad that only holds B to full and releases wins 40 of 40 at Medium and 60 of 60 at Easy, and no Medium knob closes it. The charges that land decide it.

**The lever is the full charge's damage, down: `brawl.heavy.charge.worth` [8, 10] → [6, 7].** A charge starts at the plain heavy's 6 and is full at 7.
- **Why that lever:** the send and its share (`power.json` `fullB` 1.0) are the energy model's physics and the spectacle, and `power-scale.md`'s whole table is built on them. Wear is outside the model, and it's the balance lever (`power-scale.md`: "Hit damage stays where it is").
- At 10, a full charge did about four mediums' wear in the same 0.8 s, armoured against lights, and sent as well. At 7, holding buys the armour and the send, not extra wear. That's what a hold is for.
- **QA reads it against the five pads:** the B-charge-only pad at most 55% at Medium (the one-note ceiling), and the full-kit pad still inside 35 to 55%.
- **If the charge pad is still over 55%,** the next lever is the decisive weight of a full B landed on a fighter who wasn't opened (`setup.weight` 1 → 0.5). It's never the hold's length or the send.

**Strike-only at Medium, after the stick levers did nothing (2026-11-21):**
- **It waits until the charge fix and the Medium candidate are read,** one lever at a time. The charge's lower worth weakens the computer's own charged heavies as well, so the trade a strike pad faces moves anyway.
- **If it's still under 20% then, the lever is the up-close flick's recovery, `quickRecover` 7 → 5, not its worth or stun.** That's pace, not power: the stick stays bare and lighter than B, and a quicker return lets it trade with lights up close. Stun doesn't help a pad that only flicks, because of one stun a string.

**Why the charge lands (2026-11-21, Encounter's record `docs/director/runs/01367c97/x06-charge-worth/`):** of 1,256 full charges released at Medium, 834 hit, 382 were perfect-blocked, 33 guarded, and **7 met nothing**. All 1,256 reached their release: **the computer never interrupts or evades during a visible 44-tick hold.** It stands there and waits to block at contact. With the worth cut, the charge-only pad still wins 20 of 20, and **the full-kit pad falls to 20%**.

**Ruling: the real lever is the computer's answer to a held charge, not the payoff.**
1. **Revert the worth cut** (`charge.worth` back to [8, 10]). It didn't close the exploit, and it pushed the full kit out of its band.
2. **The computer answers a visible hold during the hold** (Encounter's `ai.json`, by level, after its level's reaction time):
   - **in reach, it grabs,** because a grab beats the armour;
   - **otherwise it steps out of reach,** so the charge whiffs into its 20-tick recovery, **and punishes it.**
   - **Chances by level:** easy 0.25, **medium 0.5**, hard 0.8.
   - **It never relies on the perfect block alone.** A held charge is a visible tell, Orb's "power up at your peril", and a readable tell has to be answerable.
3. **QA reads the five pads again:**
   - the B-charge-only pad at most 55% at Medium and at most 80% at Easy;
   - the full kit inside 35 to 55% at Medium.
4. **The `setup.weight` code change waits,** and it's only needed if the answer during the hold isn't enough.

**The hold answer, one combined ruling for the last read (2026-11-21, Encounter's `pending/x06-bands/`):**
1. **Medium's chance: 0.8** (measured: the charge-only pad at 30%, inside the one-note band of 20 to 55%). **Hard's goes to 0.95,** so Hard stays above Medium.
2. **Easy's lever: both, for a grab that breaks a held charge only.**
   - **`noRegrab` doesn't start for a hold-break.** It exists against grab loops, and a fighter who chooses to hold again isn't one.
   - **The hold-break's throw is worth 1.5 times the throw** (6 → 9), with its opening as now. Breaking a charge is a punish, and it's worth what the charge would have been.
   - Easy's chance stays **0.5.**
   - **Target:** the charge-only pad at most 80% at Easy.
3. **The "otherwise" branch** (out of grab reach): **close in and grab** if the computer can reach grab range before the charge's first flash (a snap or lunge, which is Orb's well: "he must snap in to interrupt you"). **Else a dodge timed to the release:** the charge misses and he's open for the miss's ticks, so the computer punishes. **Never guard and never step out:** a guarded full charge staggers the guard, and a released charge closes 3 to 6 bh (`press-decides.md` §2).
4. **Computer against computer keeps each level's shipped pace:** Medium's `noHuman` **8** (Encounter's value, confirmed), Hard's 6, and Easy's 27 as ruled. So the AI-against-AI bands aren't moved by a rule meant for human pace.

**QA reads once:** the five pads at Easy, Medium and Hard.
- **Bands:** charge-only at most 80% at Easy and at most 55% at Medium; the full kit inside 60 to 80, 35 to 55 and 10 to 30; every one-note pad at least 20% at Medium.

## 10. X-06's final read, and what scripted pads can measure (2026-11-22, QA's `readings/x06-final-read.md`)

**The read** (40 a cell, the candidate plus the hold answer at 0.5, 0.8 and 0.95):

| | Kit | Strike | Masher | Beams | Charge |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Easy | 80% | 45 | 40 | 52.5 | **95** |
| Medium | **12.5** | 0 | 15 | 0 | 2.5 |
| Hard | 0 | 0 | 0 | 0 | 0 |

**The rulings:**
1. **Medium's hold-answer chance goes back to 0.5,** with QA's re-read there. At 0.8 the answer closed the exploit, but it also punished the kit, which charges too (32.5% with the candidate alone, 12.5% with the 0.8 answer). The grab-in-reach and dodge-on-release branches now do the work a high chance was doing.
2. **Easy's charge pad at 95%: Easy's chance goes from 0.5 to 0.65.** The kit at Easy sits at its band's top (80%), so it has room to come down a little, and no single button should be the best way to beat even Easy. **Target:** the charge pad at most 80%, and the kit inside 60 to 80%.
3. **Hard's 0% cliff is later,** after a human read. It isn't A1 work, unless Medium's re-read shows the same cliff.

**Are scripted pads a fair yardstick? For some things, not for the bands themselves.** A script is blind: it doesn't read the computer, adapt or punish, so its win rate measures the script as much as the game. **Scripted pads are the right tool for:**
- **exploits and ceilings:** no one-note pad above 80% at Easy or 55% at Medium. A script that presses one thing is exactly that test;
- **floors and cliffs:** a level where every script wins 0% has a cliff worth looking at;
- **order:** at every level the kit beats each one-note pad, and every pad does better at Easy than at Medium, and at Medium than at Hard.

**The band numbers themselves** (Easy 60 to 80, Medium 35 to 55, Hard 10 to 30) **are for people.** They're set on a human read: Orb's and Orb 2's play files, then the outside testers' (A2).

**So X-06's A1 exit, by scripted pads, is:**
- the ceilings above;
- the order above;
- **the kit at Medium at least 25%,** a scripted floor under the human band.

Hard's scripted read is reported only.

**Telling spam from a mix (2026-11-22, QA's `readings/x06-reread-hold-answer-recut.md`):** with one flat chance at Medium, no value passes both rows. The kit reads 27.5, 17.5, 10.0 and 12.5% at 0, 0.25, 0.5 and 0.8, and the charge pad 97.5, 50 and 2.5% at 0.25, 0.5 and 0.8. **(a): the computer's answer reads repetition.**
- **Medium's chance by how many holds that fighter has started in the last 300 ticks** (5 s), this one included: **the first 0, the second 0.4, the third or more 0.9.**
- **Why:** a hold that comes once in a while is a choice, and the answers at contact (the perfect block, the guard) are enough for it. A fighter who holds again and again is predictable, and the computer reads the pattern and steps in. It's an adaptive answer to repetition, Orb's "adaptive to what the player is trying to do", it applies to people as much as to scripts, and it rewards a varied attack.
- **By the numbers:** the scripted kit's holds are 300 to 390 ticks apart, so each one is the first in its window, answered at 0 (27.5%, over the 25% floor). The charge pad holds every couple of seconds, answered at 0.9 (about 2.5%, under the 55% ceiling).
- **Easy stays at a flat 0.65,** which passes. **Hard stays at 0.95,** for the human read.
- **Data:** `ai.json` `levels.medium.brawl.holdAnswer: { "windowTicks": 300, "byCount": [0, 0.4, 0.9] }`.
- **QA reads once:** the kit at Medium at least 25%, the charge pad at most 55%, and the order. **If it fails, the fallback is (b):** land at 0.5 with the exploit closed and the kit's floor marked "the scripted kit charges blindly; waiting for human play".

**Easy's shape (2026-11-22, QA's `readings/x06-landing-read.md`):** with Medium reading repetition and Easy flat at 0.65, the charge pad wins 22.5% at Easy and 50% at Medium. That's harder at Easy, which breaks the order: Easy answered every hold, while Medium leaves a lone hold alone.
- **Easy reads repetition too, more gently: `levels.easy.brawl.holdAnswer: { "windowTicks": 300, "byCount": [0, 0.3, 0.75] }`.** A lone hold goes unanswered at every level, and Easy steps in less often than Medium on a pattern.
- **Target:** the charge pad between Medium's 50% and Easy's ceiling of 80%, about 60 to 75%.
- **Lever:** if it reads over 80%, the third value goes to 0.8. Under 50%, to 0.7. The first two values stay.
- **The kit's floor at Medium waits for QA's bisect of the baseline** that GW1b moved (main alone 5%). This rule doesn't change it.

**Easy's numbers, on Encounter's probe (2026-11-22):** the charge pad's real holds come about 187 live ticks apart, so a 300-tick window mostly counts 2 (63%), and Easy answers 39% of holds, against Medium's 45%. The pad reads 100% at Easy and 50% at Medium. **Easy needs more answers than Medium to land below 80%,** because Easy's other knobs leave the pad stronger. The order line is about win rates, not answer rates.
- **Easy: `holdAnswer: { "windowTicks": 420, "byCount": [0, 0.3, 0.65] }`.** Its chances per hold stay gentler than Medium's (0.3 and 0.65 against 0.4 and 0.9), and **a longer memory catches the pattern:** at 187 ticks apart, a 420-tick window usually holds the two earlier holds, so it answers about half of them. Between the two reads (39% answered → 100%, flat 0.65 → 22.5%), that puts the pad at **about 60 to 70%,** inside the target and above Medium's 50%.
- **Lever:** if the cell reads over 75%, the third value goes to 0.7. Under 55%, to 0.6.
- **No shorter cooldown for the computer's dodge.** The computer plays by the player's rules (`modes.md`). **Its dodge on a charge's release uses the slip** (LT tap and a flick: no energy, and no 180-tick cooldown, with the slip's own third-in-3-s rule), **not the dodge-cancel.** The slip's protection makes the charge miss, as a dodge does.
- **One QA cell (Easy, the charge pad, 40), then X-06 lands.**

**X-06 lands as built (2026-11-22, QA's `readings/x06-landing-read.md`):**
- **Medium:** the charge pad reads 45%. **The exploit is closed: a pass.**
- **Easy's charge pad (90%, against the 80% ceiling) and the kit's floor at Medium (10%, against 25%): not met on scripts. Tune on human play.**
  - Easy's figure has swung with main across cuts (57.5, 22.5, 100, 90%), so 40-a-cell scripts can't place it.
  - The kit's floor waits on QA's bisect of the baseline that GW1b moved.
  - Both are read again from Orb's and Orb 2's play files, then the outside testers' (A2), against the human bands in §10.

**The training dummy and the hold answer (2026-11-23):** **the idle training dummy skips `holdAnswer`.** An idle dummy is there to be hit: to practise holds, launches and charges, and for Tools' scenes. It shouldn't grab or dodge a charge. Only the dummy set to "standard AI" (`modes.md`'s training toggles) answers holds, at its level's numbers.
**And its perfect block (2026-11-23):** **the idle dummy skips `perfectVsHeavy` too.** An idle dummy does nothing, so a held charge always connects in practice. Learning that a full charge can be blocked belongs to the dummy set to "standard AI" or to a guard toggle (`modes.md`), where the player chose it.

**Under `grabCharge` (2026-11-28, `grab-and-charges.md` G6 and G7):** the hold-break bonus of 2026-11-21 is reversed (worth 1.0, and noRegrab starts). The hold answer drops to Easy {420, [0, 0.15, 0.4]} and Medium {300, [0, 0.3, 0.6]}, with no close-in step, grabs at 35 in 100 of the answers in reach and before full, and never two grab answers running. A full charge is grab-proof. On main, with the switch off, everything above stands. X-06's one-note bands are re-read with it on.

**Amended the same day on Combat's review:** the answers that aren't a grab are split slip / give ground / guard (Easy 0.5 / 0.3 / 0.2, Medium 0.55 / 0.3 / 0.15, Hard 0.6 / 0.3 / 0.1). This replaces 2026-11-21's "never guard, never step out" under the switch.
