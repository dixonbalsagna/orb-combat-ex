# Wave 1 balance read: proposals (Game Design, 2026-11-30)

From QA's interim read of wave 1 (computer against computer, switches off against all five on, 24 matches a cell), as the EP relayed it. This is paper: each proposal names the data key, the value and why. Encounter or Simulation builds after. **(G)** marks a value with no reading behind it. Every proposal sits behind a switch that is already off on main, so the golden doesn't move.

## 1. Struggles are decided before they start

**What the code does** (`sim/director/beam.gd`):
- **The head start reads energy left.** `_power` (lines 259-261) is tier × 10 + ki × 0.35 + menace + flow. A bigger beam spent more ki, so its fighter has less power and starts behind. QA's reading is right.
- **Both holding, the point slides to the power leader.** `_holdStep` (lines 506-507) moves the point `hold` (0.03) every pulse toward whoever has more of that same power. It runs on the two count-in pulses too, so over 8 pulses that's 0.24, on top of a head start of up to 0.15. The computer on Hard always holds (`aiHold` hard 1, medium 0.5), and two computers at the same hit rate cancel each other's surges. So the start plus the slide decide: 91 of 92 on Hard.
- **A time-out is decisive by a hair.** Past `drawBand` (0.015) of the middle, the side the point is on wins, decisively (lines 660-668).

**Proposals.** All are in `interrupts.json` `beamPlays.space.struggle`, so the old struggle stays as it is. Encounter builds them.

| # | Key | Today | Proposed | Why |
| :--- | :--- | :--- | :--- | :--- |
| S1 | `power` (new) | ki left counts 0.35 a point | `{"tier": 10, "stage": 8, "kiLeft": 0}`; menace and flow as today | Power reads what was fired. `stage` is the beam's own stage (`DirBeamMove.fired`, 1 to 3); a signature's or the computer's beam counts 3 (G). At the same tier, a stage-3 beam starts 0.08 ahead of a stage 1, and a tier more adds 0.05 |
| S2 | `holdBoth` (new) | both holding, the point slides `hold` toward the power leader | `0`: both holding, the point stays | Power has had its say at the start. Holding still pushes 0.03 a pulse against a rival who doesn't hold, so the hold is the steady push and the pulses are the swing |
| S3 | `holdInCountIn` (new) | the hold moves the point on the count-in pulses | ~~`false`~~ **withdrawn: `true`** (ruling 2 below) | Was: nothing moves before anyone can surge. With S2 in, the count-in hold helps only a lone holder, the accessible path |
| S4 | `headMax` | 0.15 (from `beamStruggle`) | `0.10` | The biggest head start is one plain surge, so one pulse won more than the rival undoes it |
| S5 | `drawBand` | 0.015 | ~~`0.05`~~ **`0.03`** (Encounter's re-cut, below) | A time-out within the band of the middle detonates: both are thrown back, and nothing is decisive. Pushing still decides close ones; a sliver of head start doesn't. At 0.05 the holding-alone rule failed |

**What this should read as (G):**
- the side ahead at the start wins 60 to 70% on Hard, and 55 to 65% elsewhere;
- the bigger beam wins 60% or more where stages differ;
- time-outs fall from about 90% to about 65%, with a quarter of those detonating.

**QA's rows, read on today's trial build and again after the build, so each shows the change.** A perfect player already wins on today's build (QA, one match a variant, starting 0.43 to 0.49): surging on the beat won 11 of 12, X held with B tapped on the beat won 11 of 13, and doing nothing won 0 of 14. So the 91 of 92 is computer against computer, and the rows below measure what S1 to S5 change.

| Row | Who | After the build | Why it shows the change |
| :--- | :--- | :--- | :--- |
| A | Computer against computer | **Restated 2026-11-30:** with `fireBackMatches`, nearly every computer struggle starts level, because one beam answers the other. So from a level start, neither slot nor fighter wins more than 60% of struggles, at every level. (Was: the side ahead wins 70% or less on Hard.) | Today's 91 of 92 on Hard comes from the slide (S2, S3) and a hair's time-out (S5) |
| B | A human-timing script against Hard: holds toward between beats, and surges on 3 pulses in 4 (G), each within ±4 ticks of the beat, so sharp only sometimes. It starts behind by up to 0.10 | Comes back to win 30 to 60% of struggles | Today Hard's hold slides the point away from it every pulse. A comeback should be possible, not routine |
| C | Hold only, on both sides: the script holds toward, and Hard holds with its surges off. Equal beams (same stage and tier) | Neither side wins more than 60%; most end level or detonate | Today the slide hands it to whoever has more energy left. With S2 the point stays, so equal beams stay level |
| D | Stages differ and neither beam is a fire-back (ruling 2 below). **Read in QA's scripted rows, not computer play** (restated 2026-11-30): computer play almost never makes such a struggle, and its "stages differ" cases are fire-backs that now count level | The bigger beam's starting point is on its side in every struggle (a check, not a rate), and it wins 55% or more computer against computer | S1: power reads what was fired. Today the bigger beam wins 27% on Hard |
| E | Floors that mustn't move | Surging sharp on every beat from slightly behind wins 90% or more; doing nothing wins about 0 | Today's 11 of 12 and 0 of 14 |
| F | The old struggle (trial off) | Unchanged | The proposals are all in `beamPlays.space.struggle` |

QA builds the scripts.

**Levers:**
- `holdBoth` 0.01 toward the power leader, if power reads too weak;
- `drawBand` 0.03, if too many detonate.

## 2. Runners on the brink

**Is the wind rule reaching the computer? No, for two reasons:**
- The wind is spent only by flat-out flight (`sim/core/flee.gd:258`: the dash held).
- The computer's escape backs away without the dash (`sim/director/ai.gd:249-254`, kept since ADR 0008 because the dash made pursuits long). The escape stance flies at 1.35 times (`fighter.gd:617`): 430 × 1.35 = 580, and more as the tier's speed step rises. So it opens the gap (600) and turns its back without spending any wind.

**Why the brink computer runs so much:** below 0.3 vitality its stance pick weighs escape 3.2 against press 1.0, guard 1.6 and evade 1.2 (`ai.json` `stance.escape.hurt`). That's about 46% of its picks, and with the flee rules a turned back on the brink opens its own brink (F6).

**Is F7's 0.05 contest right? Yes. It never applies, and that's as ruled:**
- The catch is marked decisive while the back is still turned (`data.gd:165`, `melee.gd:414-416`).
- A caught runner's back turns round 12 ticks later (`turnTicks`; `flee.gd:254-256` counts down inside the exchange too), before the finisher's contest. Turning round restores 0.30, my ruling of 2026-11-29.
- So "no KO on a turned back" is expected. The price of running is the opening, the decisive catch, no guard and the core wear, not a near-certain finisher. The 0.05 stays for the rare finisher that starts before the turn ends.

| # | Key | Today | Proposed | Why | Builds |
| :--- | :--- | :--- | :--- | :--- | :--- |
| R1 | `ai.json` `levels.*.brinkEscape` (new; replaces `stance.escape.hurt` while he's on the brink with the flee rules on) | 3.2, every level | Easy 1.6, Medium 0.8, Hard 0.4 (G) | Escape's share of picks on the brink falls from about 46% to about 30, 17 and 9%. A fighter on the brink fights for it. Running becomes a rare panic, likeliest on Easy, where it reads and can be punished | Encounter |
| R2 | `vitals.json` `stamina.openPerSec` (new) | opening the gap at plain speed spends nothing | 4 a second (G); flat out keeps 6 | Opening the gap is what the wind prices, flat out or not. About 25 s of running winds him; a short run rests back. M2's row (the trailing fighter winded 15% or less) still holds | Simulation |
| R3 | `vitals.json` `stamina.restDelaySec` (new; ruled 2026-11-30 from Simulation's flee-wind park) | the wind rests the tick after the last spend | 1.5 s (G): rest starts 1.5 s after the last spend | Simulation's park: at 4 a second the computer is never winded (0 of 24 matches, lowest wind 50.6). Its runs last 6 s at most, and it rests back at 7 to 14 a second between them. Orb's complaint was a player who flees constantly, and repeated short runs are exactly that. Pauses shorter than 1.5 s (about a stance re-pick, 0.7 to 1.6 s) now count as one long run, while one run followed by a real stop still recovers in full. Not 16 a second instead: that would make a plain-speed run cost nearly three times flat out. Rows: the computer winded in some matches (more than 0 of 24); no fighter winded more than 15% of match time, the chaser included. Levers: 2.0 s if it's still never winded; 1.0 s if chasers pass 15% | Simulation |

**What this should read as (G):** openings that come from running fall from 76% to about 30% on Easy, 20% on Medium and 10% on Hard. The computer is winded in some long runs.

**QA's rows:**
- the share of finisher openings from a turned back, by level;
- winded computers per match, more than 0 and within M2's 15%;
- F6's row: finished within 60 s of the brink in 9 of 10 or more.

**Levers:**
- `brinkEscape` up a step if Easy loses its panic;
- `openPerSec` 3 if winded runs pass 15%.

## 3. Length (over 360 to 480 s at every level, both ways)

Today's wear grows faster from 8:00 (`overtime`), and the finisher's contest tilts from 8:00 (`CONTEST_TILT_AT`). Both start at the band's top, so a match has nothing pushing it to finish inside the band. The proposals are in order, soft costs first. Each one only bites a match that has already run long.

| # | Key | Today | Proposed | Why | Builds |
| :--- | :--- | :--- | :--- | :--- | :--- |
| L1 | `wounds.json` `overtime.startTicks`, `perMin` (and the fighters' own copies) | 28800 (8:00), 0.25 | 21600 (6:00), 0.40 (G) | Wear runs 1.4 times faster a minute past 6:00, and 1.8 times at 8:00. Short matches don't change | data, Simulation's files |
| L2 | `finishers.json` `contest.tiltAt` (new, in place of `exchange.gd`'s `CONTEST_TILT_AT` 480) | 480 s | 360 s | The finisher gets harder to break from 6:00, 0.10 a minute, as now | Encounter |
| L3 | `wounds.json` `fade.breath` | 100 | 60 (G) | Less wear heals in quiet spells, so a lull doesn't undo a lead | data |
| L4 | `wounds.json` `wearPerDamage` | 225 | 250 (G), **only if L1 to L3 fall short** | It shortens every match, including the ones already in the band | data |

- **Easy at about 670 s** is two weak computers, and 56 of 60 reach the cap. The human's experience is a scripted player against Easy, which was in the band (368 and 340 s, `docs/qa/readings/combat-baseline.md`). Read Easy's length with the scripted player first.
- **What this should read as (G):** L1 and L2 take 60 to 90 s off a 600 s match.
- **Simulation's rough read of L1 and L3 (2026-11-30):** the Medium median goes from 583 to 559 s, and Hard from 630 to 563 s. That's still over the band, so L2 (the contest tilt from 6:00) comes next, then L4 if needed.
- **Effects from flags 1 and 2:** S5 adds detonations, which aren't decisive, so matches run longer. R1 cuts long chases, so they run shorter. Read length after flags 1 and 2.
- **QA's row:** median length in 360 to 480 s at Medium and Hard, both ways. Easy is read with the scripted player.

## 4. Destruction (down 60 to 80% on Easy and Medium with the switches on)

**QA isolated it: the beam trial alone.** Easy's falls go from 136 a match to 37 with the trial alone, and 22 with all five switches on. The other switches overlap all-off. Encounter is counting falls by source, trial off and on.

**Target:**
- With the trial on, falls a match are within 20% of trial off, at each level and each tier.
- They still rise with tier as they do with the trial off (pillar 4).
- They never pass the collateral ceilings (`balance-targets.md` §4b).
- **The rule for the fix:** win the falls back where they were lost. If the trial's beams carve less, the beams carve more. No other source (launches, throws, mines) is raised to make up the number, because the signature's carve across the land is part of how it reads (pillar 7).

**Should S2 to S5 restore it? Partly at best, and I wouldn't count on them.**
- They change only how struggles end. More overwhelms (the carving ending) win back that one share.
- A drop of three quarters on Easy is likely more than struggles. Under the trial a held beam stops where its front is, and the computer never fires the old travelling beam that carved its whole length (2026-11-28 ruling).
- Read Encounter's count by source first.
- Then read falls again after S2 to S5, before any destruction number moves.

My earlier guess, before QA's isolation, was flag 1:
- With 87 to 95% of struggles ending on time, almost no struggle ends in an overwhelm. An overwhelm is the ending that launches the loser along the beam and carves (`beam.gd:634-644`).
- A time-out does a share of damage with no launch and no carve.
- World's meeting point (`struggle-meet`) stops both beams at their fronts.
- So S2 to S5 may bring some of the destruction back. Read destruction after flag 1 before touching any destruction number.

## Rulings on Encounter's struggle-balance park (2026-11-30)

From `docs/director/pending/struggle-balance/README.md` (computer against computer, the trial on, about 30 struggles a level).

**1. Struggles: accepted for now, with no lever pulled. QA's fuller read (rows A to F) judges.**
- **The numbers:**
  - the side ahead at the start wins 88% on Easy, 81% on Medium and 73% on Hard (QA's before: 91 of 92 on Hard);
  - the bigger beam always starts ahead, and wins 76 to 87%;
  - a quarter of endings detonate.
- **Why accept:**
  - Hard is at about the 70% I asked for.
  - Easy and Medium run higher because those computers surge on only 25% and 65% of pulses. With little pushing, power decides, and the struggle reading power when nobody pushes is right.
  - What matters on Easy and Medium is a human's comeback (rows B and C), not two weak computers.
  - My 55 to 65% for those levels was a guess, and is withdrawn. Row A now reads "70% or less on Hard; Easy and Medium are judged by rows B and C".
- **If row B fails low** (a human-timing comeback against Hard under 30%): lower `power.stage` from 8 to 6 first.
- **Time-outs are still nearly every ending.** That's fine for computers. An overwhelm needs a player who out-pushes the other by about half the line, and the carve (ruling 3) no longer depends on overwhelms for destruction.

**2. N1's four old rows: retired as written; the rule they stood for stays.**
- The rows assumed ki-left power and 8 pulses of hold, which S1 and S3 removed.
- **The rule stands.** Holding alone, with no pulses (the stick or X), beats Easy in 70% or more of decided struggles, with equal beams and after a fire-back. It's the way into struggles for a player who can't time pulses. Orb: "I still don't think I've won any beam struggles."
- **Two levers pulled to keep it:**
  - **`holdInCountIn` back to true: S3 is withdrawn.** S2 already stops the computers' slide (both holding, the point stays), so a hold on the count-in now helps only a lone holder against a rival who doesn't hold. That's exactly the accessible path: Easy never holds, and Hard always does, so it changes nothing on Hard.
  - **A fire-back counts its rival's stage** (new: `beamPlays.space.struggle.power.fireBackMatches` true; Encounter builds). A beam fired back within the warning counts the stage of the beam it answers. Why: an answerer can never charge in time, so S1 would make every quick answer start behind, the structural problem the old fire-back start had (N1, 2026-11-28). Beams fired on their own keep S1's stage, so a charged beam still starts ahead of an uncharged one.
    - **Amended 2026-11-30 (VFX's build): the higher of the two.** A fire-back counts the higher of its own stage and its rival's, each read as `_power` reads it (0 as `noStage`). Today `DirBeam._answerStage` always returns the rival's, so a stage-6 answer to a stage-1 beam is cut to stage 1. That punishes charging, and the rule never meant it. Encounter builds it, in a golden window: it moves the head start (`clash.mid`) only where an answer out-stages the beam it answers. `beam_trial_check` keeps its level row (a stage 1 answering a stage 3 starts level) and adds one: a stage 6 answering a stage 1 starts on the answer's side, by the same head as unanswered beams.
- **For the picture to match** ("the start must look like what it is"): the answering beam should swell to the stage it counts, over the count-in. That's VFX's, and changes the look, so it goes through the look gate.
- **Row D now reads:** where stages differ and neither beam is a fire-back, the bigger beam starts ahead every time and wins 55% or more.

**3. Destruction: pull the carve's structure factor for the trial, 1.25 (G).**
- **The numbers:** with the carve running on to the old beam's length and the biome variant, Medium is at 87% of trial off and Hard at 85%, both inside. Easy is at 65% (82.7 against 126.8), short of 80%.
- **The cause is still the beam** (66 against 94 from its carve), so the falls are won back there, by the rule above.
- **New key `beamPlays.space.carve.structMul` 1.25 (G)** multiplies the variant's own `structMul`. The variants keep their ratios, and `sigvariants.json` (shared with the trial-off game) doesn't change.
- **Not the longer carve:** Encounter found Easy's beams carve less because of where its fights are and how they aim, not how far the carve runs. Running the carve on past the old length would fell buildings far behind the target, while a harder bite fells more of what the beam actually crosses.
- **Rough sums (G):** Easy's carve 66 × 1.25 brings it to about 99, 78% of trial off; Medium about 135 (104%), Hard about 156 (97%).
- **Rows:**
  - Easy 80% or more of trial off;
  - Medium and Hard 120% or less;
  - still rising with tier;
  - under the collateral ceilings.
- **Lever:** 1.3 if Easy stays under 80% and the others stay under 120%.

**Follow-ups from Encounter's re-cut (2026-11-30; Easy, `beam_trial_check -- --ci`, 12 each, with `holdInCountIn` true and `fireBackMatches` on):**
- **`drawBand` 0.03, taken (S5 is now 0.03).**
  - At 0.05 the holding-alone rule fails: equal beams won 8 with 2 draws, after a trial fire-back 6, and holding X 8.
  - At 0.03 it passes: 10, 11 and 10, with no draws.
  - The cost is fewer detonations. Those end nothing, so it also trims match length (flag 3). A lead at time-out still has to beat about one pulse of hold.
  - **The full-size read (follow-up, 2026-11-30): (b), the draws are the defect.** An early answer held alone against Easy goes 57 wins, 20 losses and 23 detonations in 100. CI's 12 seeds (9 of 12) were a lucky slice.
    - **The row already reads both ways, and stays:** wins at least 70% of decided struggles, *and* at most 10 detonations in 100 (`beam-physics.md`'s acceptance). 74% of decided passes the first; 23 fails the second. No row change.
    - **Why it's a defect:** a lone holder against a rival who doesn't hold isn't an even struggle, and the beams detonate only when the struggle is truly even. A detonation answers neither half of Orb's "Can you tell who is winning, and why?", and ends nothing, so it lengthens matches too.
    - **Encounter finds why an early held answer draws so often** (where the point is at time-out, by pulse, against the band). Levers, in order:
      - if the draws are leads of about one held pulse caught by the band: `drawBand` back toward 0.015 **for fire-backs only**. S5 widened the band so a sliver of head start wouldn't decide, and `fireBackMatches` now starts a fire-back level, so there's no sliver to guard against. Read against rows A and C.
      - if it's something about the early answer itself (the count-in, the ease to the start): fix that, and tell me what it was.
      - not Easy's `aiHit`: that's the lever for wins, and wins of decided already pass.
    - **CI's row runs the full 100** where time allows. Otherwise its 12 are a smoke check, and the 100 are the verdict, read before landing.
    - **Traced (Encounter, 2026-11-30): (a), a fire-back starts on tier and stage alone.** Every answer started at 0.55: `fireBackMatches` levelled the stage, but the attacker kept his 10-point menace or flow edge. The hold moves the point 0.03 a pulse over 8 pulses, and Easy's surges 0.10, so endings sit on 0.10 steps. All 23 detonations were the 0.51 step, not a held pulse caught by the band. Neither of my levers touched it: `drawBand` 0.015 changed nothing, a band under 0.01 gives 57 / 43 (57%, fails 70%), and the count-in and the ease were sound.
      - **The rule:** a fire-back's head start counts tier and stage (the higher of the two, as amended) and nothing else. Menace and flow edge are left out, on both sides. Every other struggle (air meets, lit meets, a heavy blast into a beam) keeps the full `_power`, so row D and pillar 5's menace still show where nobody answered. Encounter's measure: 80 wins, 20 losses, 0 detonations. Read against rows A and C.
      - **Corrected the same day (Encounter's re-trace): the cause was a handicap, not menace or flow.** Both sides' `_power` were equal (34 and 34). The 0.05 was the heavy blast's own −10 (`templates.json` `heavy_blast`, `clashScoreAdd` D −10), which the stick's fire-back answered through. **So the rule is narrower: a fire-back isn't a heavy blast.** It drops that −10: the stick's beam fire-back, the defender's own signature fired back, and a trial beam's `firedBack`. A heavy blast pressed into a beam keeps its −10, which is the directive's disadvantage. **Menace and flow edge stay in `_power` for fire-backs,** as the late fire-back ruling had them. They weren't the cause, and nearly every struggle is now a fire-back, so leaving them out would erase the villain's menace from struggles (pillar 5). If menace or flow brings a fire-back's detonations back over 10 in 100, it comes back to me.
      - **Why:** the fire-back is the struggle a player makes on purpose, and holding is its accessible way in (Orb: "I still don't think I've won any"). A 10-point edge there was never a visible advantage. It only turned a newcomer's hold into a detonation about one time in four, which shows neither who's winning nor why. Tier still counts, because a higher tier is power the player can see (pillar 4).
      - **Not (b):** 23 detonations is the defect ruled above. **Not (c):** the hold step and surge size touch every struggle at every level, to fix one start.
      - **This amends the late fire-back below:** under the trial its 0.55 start becomes level too.

- **The late fire-back at the old travelling beam: accepted at 5 of 12.**
  - It starts at 0.55 because the attacker's tier, menace or flow edge now shows. Before S1, the answerer's ki left hid that edge.
  - That's power reading what's really there, not a fault. **Amended 2026-11-30 (Encounter's draws trace, above, as corrected):** its 0.55 was the heavy blast's −10, which a fire-back no longer carries, so it starts level where power is level. Tier, menace and flow still show.
  - Putting ki left back (even at 0.1) would bring back the rule that made the bigger beam lose.
  - The holding-alone rule covers the trial's own fire-back, which passes. Under the trial, the computer never fires the old travelling beam (2026-11-28).
- **VFX** will make the answering beam swell to its rival's width over the count-in, so a start that is now level looks level.

## 5. The Protagonist under band (QA's final read, `docs/qa/readings/wave1-balance.md`, 96 matches a cell)

- **The numbers:** wins off to on: Easy 43 to 39%, Medium 47 to 31%, Hard 42 to 44%; pooled 43.8% (38 to 50) off and 37.8% (32 to 44) on. The band is 45 to 55, and at this size a gap under about 10 points is noise.
- **Ruling: no fighter lever now. Wait for QA's re-read after struggle-balance and flee-wind land.**
  - The drop with the switches on sits in one cell, Medium (31%). Medium is also where brink running was heaviest (77% of openings) and where the struggle rules were broken; both are being changed.
  - Tuning a fighter against those would aim at a moving target.
- **A guess to check in the re-read, untested:**
  - The Protagonist's lure (`ai.gd:184-190`) leads the fight away from people with the dash held, flying away from the rival.
  - Under the flee rules that opens the gap: after 1.5 s his back turns, his guard drops, and on the brink it opens his own brink.
  - R1 changes only the escape stance, not the lure.
  - **Ask QA to split turned-back time and brink openings by fighter, and by cause (the lure or the escape).**
  - If the lure is it, the fix is in the lure (giving ground facing the rival under the flee rules), not in the fighter's numbers. The rules read movement, not intent, so a player who leads a fight away faces them too.
- **If the Protagonist is still under 45% with the switches off after the re-read:** that gap was already there before wave 1, and a fighter lever is wanted then. Which one is picked from the re-read's rows.
- **QA's by-fighter read (`docs/qa/runs/b359275d/wave1/flag5-by-fighter.md`): the guess was half right.**
  - The lure is most of the Protagonist's turned-back time: 6.2 s a match, against 2 to 4 s from escape (the Rival has 0.8 to 2.5 s).
  - But his brink openings come from the escape stance (83 to 100%), with the lure at most 15%. On Medium, 24 of his 32 losses had a turned-back opening.
  - **So R1 (fewer brink escapes) aims at the right thing, and a lure-only fix wouldn't.** The lure stays as it is for now: its turned-back time costs guard and wear but rarely the brink.
  - Row D before the struggle-balance park: the charged beam started ahead only 5.5% of the time and won 22%.
  - No action until the re-read.

## 6. Rulings on QA's re-read (2026-11-30; `docs/qa/readings/wave1-reread.md`, main 23f4848b)

What 23f4848b carries: the struggle levers, R1 to R3 and L2 (the contest tilt from 6:00). **L1 and L3 aren't in it:** they're in golden window 2's certified target (Simulation's `length-proposed.patch` 0c6e23bb), not landed. The new levers below need a golden window too, so they go in one after window 2, together, and QA re-reads once.

**1. Length (673 / 602 / 671 s; the cap at 84 / 28 / 78%): pull L4 now.**
- Simulation's read already showed L1 and L3 falling short (Medium 559, Hard 563 with the switches off), and the switches on add 50 to 60 s. So "only if L1 to L3 fall short" is met.
- **L4: `wounds.json` `wearPerDamage` 225 → 250 (G),** Simulation's data, in the window after window 2.
- **Rows:** median in 360 to 480 s at Medium and Hard, both ways; and **the 10th percentile at 300 s or more** (Orb's "five minutes or more", and the floor that 10-05's 330 nearly broke at 293).
- **Lever:** 275 if the medians are still over the band and the floor holds.
- **Pulled: 275 now (follow-up, 2026-11-30).** Simulation's rough read at 250 (8 a cell, all KO): medians 492 / 510 / 498 / 559 s (Medium off, on; Hard off, on), all over 480; 10th percentiles 448 / 451 / 418 / 524, all well over 300. That's the lever's test, met everywhere, so 275 goes in before QA's window-3 blocks and QA reads once. Expected from 225 → 250 (about 12% shorter): medians near 445 to 505, floor near 380. **Next step, same test:** 300 if a median is still over 480 and every 10th percentile holds 300 s or more.
- **275 didn't move the length; the brink is the gap (follow-up, 2026-11-30, Simulation's probe `docs/sim/runs/87b429e8/length-l4/at-275/probe/`).** The first brink came 37 s sooner (437 → 400 s), and brink to KO grew from 59 to 94 s. Contests are about 6 s a match. **57 of the 94 s have no opening on him at all:** the first comes a median 33 s after his brink, then about one every 38 s, and opening to finisher takes another 14 s. Two of 32 had no opening at all and ran to the cap (one on the brink from 373 s).
  - **Ruling: the computer moves in for the kill (Encounter's: `ai.gd`, `ai.json`).** With its rival on the brink, the computer presses: its level's `brinkHunt` press weight replaces its fresh or hurt one, and its lull before an attack shortens. With him open, it goes straight for the finisher, attacking within `GAP_SOON`. Easy hunts least and Hard most. First values are Encounter's.
  - **Why:** the brink is the climax (`spec-wounds.md`: the call-out, finisher attempts, struggles, Rallies and comebacks). Today the computer plays it like any other minute, which is the dead air the set-up ruling refused by another route. A rival who smells blood is the genre's climax, and it's what a player on the brink should feel coming. More exchanges also give the fighter on the brink more turns to answer, so it's a faster climax, not a quicker death. It's the everyday form of the idle-pad push (`power-scale.md`), which stays.
  - **What doesn't move:** the loser's closes (21 of 56 openings) stay his turn: the stance read, Spite, the comeback. Contest survival and L2's tilt stay. **Encounter checks the opening's dropped guard is real:** a fighter who's open shouldn't still be picking his hurt guard weight (the set-up rule: a visible stagger and a dropped guard). If he does, that's a fault against the spec, fixed with this.
  - **The two matches with no opening:** Encounter reads why the rival won no decisive exchange in up to six minutes. If the hunt doesn't end them, it's a separate fault.
  - **L4 stays 275 in window 3.** At 275 the first brink is 400 s, inside the spec's 4:30 to 7:00. At 250 it was 437 s, past it. Every 10th percentile is 364 s or more. No split probe at 250 is needed: the dead time is in how the computer plays the brink, not in the wear.
  - **Rows:** brink to KO a median of 45 to 90 s (the spec's band) at Medium and Hard, both ways. The match rows stand: median 360 to 480 s, 10th percentile 300 s or more. The loser's closes, contests and survivals are reported. No match has a rival on the brink for over 3 minutes without an opening.
  - **Window:** window 3 if Encounter can build it in time, so QA reads once. Otherwise the window after, with QA's window-3 length as the baseline. If medians are still over 480 with the hunt in, the next step is 300, on the same test as before.
  - **The hunt measured (Encounter, `docs/director/runs/58ef2e2a/brink-hunt/`, 8 a cell): parked for window 3, and 300 waits for QA.** Brink to KO is 50 / 82 / 77 / 43 s, inside the band everywhere. Match medians are 451 / 472 / 464 / 503 s, with every 10th percentile at 398 s or more, no time caps, and the longest brink with no opening 142 s. Closes 26 → 22 and survived contests 5 → 3: the loser's turn is still there.
    - **Hard-on alone at 503** is one noisy cell of 8 (a stronger first set read 60 s brink to KO there). L4 shortens every match, including three cells already in the band, so it isn't pulled for one cell on 8 matches. QA's window-3 blocks judge.
    - **On QA's read:** 300 if two or more cells are over 480 and the floor holds. A lone Hard-on cell over by 30 s or less is accepted: two close computers with every switch on make the longest fights, and that's still well over the 5-minute floor. If it's over by more, it comes back to me for a Hard-only lever.
- **Easy:** accepted as computer play (two weak computers). QA reads Easy's length with the scripted player, as flag 3 asked. It wasn't in this re-read.

**2. Openings from a turned back (92 / 41 / 26%): one lever, on the lure. Easy is accepted.**
- **Medium and Hard halved.** What's left grew in one place: the Protagonist's own dash. His turned-back openings come 36% from the dash on Medium and 70% on Hard, and the Rival has none. That's the lure (`ai.gd:184-190`): he leads the fight away from people with the dash held, and on the brink that opens him at once (F6).
- **Lever: the lure yields while he's on the brink** (as F6 reads it), with the flee rules on or off. Encounter builds it, in the window after window 2.
  - At the end, a hurt hero fights where he stands. It still leads the fight away whenever he can afford to, so the personality stays.
  - This lever is the AI's, not a fighter number. A person playing him never lures.
- **Easy accepted.** It makes few openings of any other kind (72 a batch), so the share runs high. Its runner is opened at once and finished: 83% inside 60 s. That's the punishable panic R1 meant Easy to keep.
- My 30 / 20 / 10% were guesses. The row now reads: Medium and Hard fall again after the lure lever.
- **Encounter's lure-brink read (2026-11-30, `docs/director/runs/9822a08f/lure-brink/`, n 24): accepted. Wait for QA's window-3 re-read.**
  - The lure's share went to 0 on Medium and Hard. His brink openings fell 43% on Medium (0.58 → 0.33 a match) and to 0 on Hard.
  - Medium's remainder is all escape stance (8 of 8), which this lever doesn't reach.
  - The side effects (Medium F6 70.8 → 58.3%, the Protagonist's Medium wins 37.5 → 25%) are within noise at 24 matches. No lever is pulled on them.
  - **Levers set now, so the re-read can act without another round:**
    - Medium's turned-back share still over 20%: `brinkEscape` Medium 0.8 → 0.6 (Encounter).
    - Medium F6 still under 60% after L3 (window 2) is in: it comes back to me with the brink split by what extended it.
    - The Protagonist: item 5's next step.

**3. Brink wind: accepted.**
- The wind prices long runs, and it's seen: 20 to 26% of matches have a winded fighter. That's its job. R1 took the running off the brink, so few windings happen there. "Tires at the brink" was my guess at the result, not a rule.
- **M2's 15%:** 5 of 576 fighter-matches are over, the worst at 16.6%. That's accepted. The lever stays `openPerSec` 3 if it grows.
- **F6 (83 / 56 / 91% against 90):** the switches beat off at every level (60 / 47 / 68%). Medium's long brinks are a lull letting the brink fighter breathe back out. That's L3's target (`fade.breath` 60, in window 2). Re-read F6 after window 2, with no other lever.

**4. Row B (61.9%, 57 to 66, against 30 to 60): accepted.** It's just over, and the error favours the player. That's the side Orb asked for ("I still don't think I've won any beam struggles"). The lever if it ever must come down is `power.stage` 8 → 10, not pulled.

**5. The Protagonist (42.7% pooled, switches off): yes, the rule asks for a lever. It's item 2's.**
- Two reads in a row put him under 45 with the switches off (43.8, then 42.7), so it's a lean, not one draw.
- The lean is computer play, and only his computer carries a cost the Rival's doesn't: the lure (5 to 8 s a match spent flying away, and on the brink). So the first lever is item 2's, on the AI, not his numbers.
- **If he's still under 45% with the switches off after it:** QA splits his switches-off losses by how they opened, from the records, Combat proposes one number on his kit, and I rule.

**6. Destruction (tiers 1 to 3 under off; Easy 60%; Medium tier 4 at 127%): a carve factor by tier.**
- One factor for every tier can't reach both: 1.3 would lift tiers 1 to 3 and push Medium's tier 4 further past 120%. The trial's carve climbs more steeply with tier than the old beam's.
- **Lever: `beamPlays.space.carve.structMul` becomes one value a tier,** Encounter's. It's set from Encounter's falls-by-source count, split by tier, so each tier comes back where it was lost. That's the same rule as before: the beam wins its own falls back.
- **Rows:** each tier at 80 to 120% of off at every level, still rising with tier, and under the collateral ceilings.
- **Read with `beam_segments` on,** after Simulation's fix, since Orb's build turns it on. A segmented beam has to carve like the one it replaces.
- **The tier factors: option (c), ruled 2026-11-30 on Encounter's carve-tiers count** (48 matches a level, five switches on, one factor of 1.25):
  - **The rule is per beam:** a trial beam bites like the old beam at the same tier. The old beam lost its bite at T3 and T4 (27 to 39% under, every level), so that's where it's won back. **First values about [2.4, 2.0, 1.7, 1.9]** for T1 to T4, from Encounter's per-beam count.
  - **Not (a):** it leaves Easy's T3 and T4 at 66 to 74%, a bite still lost.
  - **Not (b):** it bends the factors to make each match's total land, which mixes the bite with how often the computers fire.
  - **The overshoot is the beam rate, not the bite.** With the switches on, Medium and Hard computers fire about 50% more beams (Easy's don't). A player fires as often as they choose, so the factor mustn't be tuned against the computers' cadence.
    - Medium's and Hard's T3 and T4 over 120% a match are accepted where the per-beam row holds. Higher tiers wrecking more is pillar 4.
  - **The rows:**
    - per beam, the trial's carve at 80 to 120% of the old beam's, at each tier and level;
    - per match, falls by tier reported, with no band at T3 and T4;
    - T1 and T2 can't destroy the planet (P3);
    - the bite rises with tier. Encounter's reading is accepted: falls a match needn't rise from T1 to T2, since fights spend longest at T1, even with the switches off.
  - **The cadence lever stays parked** (Encounter's: the computers' trial beam cadence). QA's window-3 re-read reports beams a match by level. The lever is pulled only if length or the feel points at beam spam, never for the destruction count.
  - **Measured (follow-up, 2026-11-30): the bite is done, and the gap is reach. Park Encounter's knee [1.25, 2.0, 1.7, 1.9], then split by ending.**
    - At T2 to T4 the per-beam carve plateaus at about 70% of the old beam's whatever the bite (nothing above about 1.7), and Medium's T2 sits at 33% at every value. The trial line meets fewer buildings: its carve-on runs only when the beam isn't stopped or answered. No factor wins that back, so the factors stop at the knee.
    - The knee holds the other rows: T1 in at every level (116 / 82 / 82%), the bite rising with tier (0.31 / 1.0 / 1.7 / 2.85), §15's caps untouched (worst T2 match 42 falls against off's 38). It can go into the window with L4.
    - **The per-beam row is recorded as missed at T2 to T4** (Easy 92 / 71 / 66%, Medium 33 / 76 / 69%, Hard 75 / 71 / 79%). It stays open until the reach lever is found.
    - **Next: Encounter's split read** of the per-beam carve by how each beam ended (hit, guard, dodge, escape, struggle, answered; held against turned), at each tier and level, against the old beam's same ending. Medium's T2 at 33% is the first thing it should explain. Not waiting for the stream-carve read: that changes turned beams, and the loss is in stopped and answered ones.
    - **The rule for the reach lever:** a beam carves what the player sees it cross, up to where it's stopped, never past a stopped front (the 2026-11-28 held-beam rule stays). The falls are still won back by the beam, never by another source.
    - **Early split, Medium T2 (Encounter):** 46% end in a struggle, 38% stay in the air the whole way, and only 7% reach the ground and carve on. Those 7% fell more than the old beam's, so the bite holds and the gap is how beams end. **I rule on the full read.** It should give falls per ending, trial against the old beam's same ending, and what each ending crosses on screen. Where to look first:
      - **the struggle's ending:** today only an overwhelm carves. A time-out and a detonation fell nothing, though both happen on screen at full power.
      - **air endings that cross nothing fell nothing.** That's where the fight is, not a fault in the beam (as ruling 3 found for Easy), and no lever reaches past what's seen to make up for it.
    - **The full split (Encounter, `docs/director/carve-split-read.md`, 2026-12-01): the carve-on is in the rule, and it gets drawn. No reach lever.**
      - **What "stopped" means.** A front is stopped when something holds it: a struggle's meeting point, a body, an answering beam, a cut. Nothing carries on past that, and that's the 2026-11-28 held-beam rule. A front that reaches its length or meets the ground isn't held. The beam blasts on through, out to the old beam's length (`carve.through`). That's ruling 3's carve and the stream ruling's "the line it ends on blasts through", already ruled. It stays.
      - **But it has to be seen.** 74 to 85% of the trial's beam falls are that carry-on, and the drawn line stops at the front. So the look shows the beam's energy running on: from where the front stopped, along the carve's line, at the carve's own pace, ending in its blast. Buildings falling with no beam reaching them is exactly what the rule is for. The old beam never had the problem, because it drew its whole line.
      - **Who draws what:**
        - **Encounter:** the carry-on as an fx event the render reads: start, line, pace, end, and the stream's hand-over to its newest line. Skip it if one already carries all that. Its hit reach doesn't change: the carry-on is scenery, and the beam's reach stays its hit reach (beam rows untouched).
        - **VFX:** draws the carry-on as the beam's energy (core and glow) travelling the line and bursting at its end. It ends on the burst: no fade, no dissolve. It goes through the look gate (side-by-side, both flash modes).
        - **Rendering:** nothing new. The scorch, the trench and the falls are already drawn by the terrain and structures. It tells the EP if VFX needs a hook.
        - **Camera:** reads whether the carry-on's end lands in frame at the usual fight framing, reported with no lever yet. Falls off screen tell nothing.
      - **Until it's drawn,** the carve-on stays on. Taking it off would cut about four fifths of the trial's beam destruction (pillar 4), and the falls themselves are seen.
      - **Struggles:** no change. Their lines are in the air (at most 0.75 falls a match to win back), and a detonation already falls by its blast.
      - **Camera's framing read (2026-12-01, `docs/camera/runs/f35baaa/carry-on-frame/`): (c), the world reacts out of view, and the ear carries it.** The carry-on's end is in frame 0 times in 28, a median 4 screen widths past the edge. Even the front's ground-stop is off screen in 16 of 19, because the beam flies out of frame first.
        - **The rule, amended:** the player must see the beam *go there*. It leaves the frame lit, on its line, so its cause is never in doubt. What it fells out of view is the world reacting: the scars stay for the fight to meet later (pillar 1, the planet is the arena), and a landmark that falls already gets its live camera cut (`spec-wounds.md`).
        - **Owners:**
          - **Audio:** a distant impact at the carry-on's end, heavier as it fells more, so the ear tells what the eye can't (chunky, not tinny);
          - **VFX:** the carry-on draw stays for the few stops that are on screen (3 of 19);
          - **Camera and Encounter:** confirm the landmark-fall cut fires when a carry-on fells a landmark.
        - **The landmark-fall cut was never built** (Camera checked: 1 landmark fell off screen in 12 matches, during a carry-on, with no cut). **So: Camera's (a), a cut-in panel of the fall,** a new kind beside "double", on the damage-inset park's plumbing. The fight stays on screen.
          - **How rare:** every landmark that falls off screen gets one, one panel per landmark. That's about one in 12 computer matches, rare enough that it never needs a cap of its own. It counts against the cinematic ration like the rest.
          - **Rules:**
            - never over a fighter;
            - in and out on a hard edge, with no fade, dissolve or slow wipe;
            - it honours Reduce flashing;
            - it never starts during a finisher, the KO, or a struggle's start;
            - it starts within half a second of the fall or not at all, because a late panel shows old news.
          - Length and corner are Camera's.
          - **Not (b):** two whole-screen changes take the fight away for a fall the player didn't cause by looking.
        - **Not (a):** a camera chasing a beam front four screen widths away, for every beam (a player fires about 17 a match), takes the fight off screen. That's the whip Orb's smooth-camera rule refuses.
        - **Not (b):** it cuts about four fifths of beam destruction (pillar 4).
      - **The per-beam row closes, recast.** Compared on the ending both builds share, "answered", the trial falls the same a beam (3.7 against 3.8 at Medium, 7.0 against 7.3 at Hard), so the bite is at par. The rest of the old row compared unlike things. More trial beams end in struggles because N1 made struggles happen, and air endings are where the fight is. The knee stands, and no reach lever is pulled.
- **A turned stream carves on along its newest line only: option (b), ruled 2026-11-30 on Simulation's stream-carve.**
  - **What it sweeps on screen, it carves** (Simulation's "every segment carves its own flight"). That's the sweep, and it stays.
  - **Beyond where the stream stops, one line carries on, not a fan.** When a newer segment is spent, it takes over the carry-on, and the older one stops where it got to. A held stream is unchanged. A turning stream scorches what it crosses, and the line it ends on blasts through to the old beam's length.
  - **Why not the wedge:**
    - At 24° a second, its far end is about 8,000 units across, out of sight. Falls the player never sees tell nothing, and they'd spend the fall cap the visible ones need.
    - Waving the beam would then multiply destruction. That breaks the per-tier rows above, and at low tiers P3's "no fight destroys the planet".
    - Unmerged carve lines in the air also cost Performance for nothing seen.
  - **If Orb wants a bigger sweep,** the lever is the visible sweep (a wider carve along the stream's own path), never the unseen fan.
  - **Encounter's carve-tiers read** reports turned beams' falls against held ones, with no band. If turned beams fell fewer than held ones, the carry-on hand-over is the place to look.

## 7. Rulings on QA's window-3 re-read (2026-12-01; `docs/qa/readings/wave1-window3.md`, main 02fc5163)

**1. Length: L4 → 300 (G), in window 4 (Simulation). Easy gets nothing more. The switches-on arm gets a split before any other lever.**
- **The trip:** Easy's computer cells aren't the row (ruled: two weak computers). Without them, Hard off 491, Medium on 513 and Hard on 583 are over 480: three cells. The lowest p10 is 350.
- **Why the wear lever works now:** the brink is in band at Medium and Hard (59 to 79 s), so what's left is the time before it. At Hard with the switches on, the first brink comes near 8:30, past the spec's 7:00. Wear is the lever for that.
- **Why only one step:** Medium off is at 436 with a p10 of 350. One step takes it to about 400 and 320. Two would break the 300 floor. No single global step fits both Medium off and Hard on: they're 150 s apart, and the band is 120 wide.
- **Easy:** with the kit script it already ends in about 5 minutes (299 / 281 s), so wear isn't what's long there. QA reports the script's length at 300, with no band. A scripted kit player isn't a newcomer, and Orb's own Easy matches are the real read.
- **The switches-on arm (Hard on stays about 50 s over after 300):** first a split from Simulation, like the brink probe. It shows where the on arm's extra pre-brink time goes, off against on, by source of wear and by time spent: struggles, the flee rules, grab charges, beams. The lever comes from that, in a later window. Not another wear step: the floor won't take it.
- **The on-arm split (Simulation, `docs/sim/runs/eed10810/onarm-split/`, Hard, 48 pairs): (a), a running spell doesn't fade, for either fighter.**
  - **What it found:** the on arm runs 83 s longer and doesn't hit softer: wear a fighter-minute is 2% lower. The extra time is wear that fades and is earned again, about 61 s a match. It fades in the 58 s more spent running or apart before the brink. F7 already stops fade, but only while the fleer's own back is turned.
  - **The rule (Simulation, behind `flee_rules`, golden-neutral on main, in the combat set's window):** no wear fades on either fighter during a running spell, the flee or the chase as the flee rules count it. That covers the fleer facing forward and the chaser. F7 is extended from the turned back to the whole spell.
  - **Why:** running to heal is the exact fault Orb named (a player who flees constantly). A chase is the fight, not a rest, so neither side recovers in one. Fade stays for what it's for, the breath between exchanges when the fighters hold apart (L3's `fade.breath`), and that keeps the brink's comebacks.
  - **Not (b) first:** a longer quiet wait slows every lull, including the real breather, to get at the running. It's the next step only if (a) falls short.
  - **Rows (the combat set's read, with L4 300):**
    - fade during running spells 0 on the on arm;
    - the off arm unchanged;
    - Hard on's median toward 480, with the lone-cell tolerance of 30 s or less as before;
    - fade while apart reported, so the breath between exchanges is still there.
  - **Pre-set:** if Hard on is still more than 30 s over, (b) follows: a longer quiet wait before low-wear fade while the flee rules are on, with a first value from Simulation.
  - **(a) measured (2026-12-02, `docs/sim/runs/578e0997/spell-fade/read/`, Hard, 48 a side): accepted at the line, and (b) isn't pulled yet.**
    - **The read:** spell fade 0, met. The off arm is unchanged, met. Hard on's median fell from 540 to 513 s (95% from 492 to 528). Fade while apart is down 16%, and the breath between exchanges is kept.
    - **Why not (b) now:** 513 is 3 s past the 510 line, with the interval on both sides of it. And two parked changes still shorten Hard on: brink-close's A (Hard on's brink to KO 61 → 39 s) and the Protagonist's `dmgMul` 1.02. Pulling (b) before they land would aim at a number that's about to move.
    - **The pre-set moves to the combined read:** QA's read with (a), A and `dmgMul` together. (b) follows only if Hard on's median is still over 510 there.
    - **The slot swing** (slot 2 won 30 of 48 with the lever, against 21 of 48; p about 0.11): no QA batch before landing. One cheap check, though: **Simulation confirms from the code that the spell test is slot-symmetric,** the same predicate for both fighters with no dependence on slot order in the tick, before it lands. QA's combined read then holds row A (neither slot over 60%). If a slot is over there, Simulation traces it.
    - **QA's row reads the flee rules' own spell count,** not QA's wider "running" bucket. That bucket covers more than a spell, so fade in it isn't a fault.
- **Hard off's brink to KO, 41 s (4 under the band):** accepted. Two sharp computers finish fast, and it's the only cell under.

**2. Medium F6 on (36.5%): no lever. The row is recast to what F6 is for.**
- QA's split shows the slow brinks are made of exchanges the brink fighter *wins* (0.43 closes a match against 0.09), not survived finishers or running. That's the brink working as the climax: his turn, Spite, the comeback, which the hunt ruling protected.
- The brink's length is the band's to judge (45 to 90 s). Medium on is 72, inside it.
- **F6's row now reads only what F6 rules:** a fighter who turns his back on the brink is finished within 60 s in 9 of 10. The brink as a whole is read by the band.
  - **Clarified for QA (2026-12-01): it counts from the turn itself** (the collector's `backsBrink`), once per brink stretch, from his first turn in it. Not from the opening the turn makes: a second turn inside one opening isn't a second run.
  - **The bar, corrected:** 9 of 10 contradicts §2, where the price of running is the opening, not a near-certain finisher, and the fighter on the brink can still win it back. So the row reads: **a brink stretch with a turned back ends in a KO within 60 s more often than one with no turn, at every level, both ways.** Running on the brink has to cost more than fighting there. The shares are reported. If it costs no more at some level, it comes back to me.
- The later first opening on (43 s against 23) stays inside the band. Reported, with no lever.

**3. `brinkEscape`:** doesn't trip (12.4%). The lever stays parked.

**4. No brink over 3 minutes without an opening (on: 5 of 288).**
- **Easy's 4 are accepted as computer play.** Easy hunts least by design, which is a newcomer's breathing room on the brink. When the Easy computer is the one on the brink, the player does the hunting.
- **Medium's 1:** Encounter reads that match for its cause. If the computer stopped pressing (a gap in the hunt), Encounter fixes it in window 4. If it's something else, it comes back to me.
- **The row now reads:** none at Medium and Hard; Easy reported.
- **Medium's one (seed 3010), traced by Encounter (2026-12-01): (1), the hunter closes its string.** Two director gaps are being fixed (the struggle's brink mark, and the HIGH ARC send skipping decisive), and they clear that match on their own. The third cause is general: while hunting, Medium's brawls are almost all lights (`mixMedium` 0.004, `mixHeavy` 0.002). The in-string launcher fires only on a rival reeling from a medium or heavy, so the hunter lands 8 to 145 lights and the brawl idles out with no send. That's the dead air the hunt ruling refused.
  - **New key `levels.*.brinkHunt.close` (Encounter):** with the rival on the brink, the share of brawl strings whose last press becomes the launcher, with no reel needed. **Easy 0.10, Medium 0.25, Hard 0 (G).**
  - **Hard gets none:** it already closes (`anywhere.inString` 0.2, `launcher` 0.6), and its brink to KO with the switches off is 41 s, under the band's 45. Hard's value is read again only if its brink goes over 90 s.
  - **Easy gets the least:** the hunt's breathing room for a newcomer stays.
  - **It's the ordinary launcher,** with its wind-up, and it can be guarded, parried or read like any other. Only the computer's choice skips the reel. The fighter on the brink keeps his answer, so the closes stay his turn. A player can already end a string with a send whenever he likes, so this gives the computer nothing a player lacks.
  - **Not (2):** a heavier mix while hunting still waits on a reel and a 0.12 draw, so it would only thin the dead air, not end it.
  - **Not (3) alone:** the director fixes clear one match, not the pattern.
  - **Encounter's park (2026-12-01, `docs/director/pending/brink-close/`): A accepted, and Medium accepted.**
    - **A (the struggle's brink mark) is a fix,** so its effect stands. Hard with the switches on drops from 61 to 39 s brink to KO, beside Hard off's 37. "Hard unchanged" meant C stays 0 at Hard, not that a fault stays.
    - **Hard's band floor becomes 35 s (35 to 90).** Two sharp computers, or a Hard hunter on a player, close fast, and that's what Hard is. The fighter on the brink keeps his turn: closes and contests are still reported.
    - **Lever, if Hard goes under 35:** its `brinkHunt` press or urge down a step (Encounter's). Never by undoing a fix.
    - **Medium off at 44 s, 1 under the 45:** accepted. That's noise at 48 a cell, and Medium on is 47. If QA's 96-a-cell read puts Medium under 40, Medium's `close` goes from 0.25 to 0.20.
  - **Rows (window 5, read together with the two director fixes):** no brink over 3 minutes without an opening at Medium and Hard; brink to KO 45 to 90 s at Medium; Hard unchanged; hunting brawl strings that end with no send, reported by level.

**5. `beam_segments` (the stream) becomes part of the trial.** It now carves like the beam it replaces (Medium 95.3 against 94.4), which was the only design hold.
- It's on whenever `beam_trial` is on, and it becomes the default when the trial does.
- A switch of its own stays only for tests and probes.
- QA's on set gains it from the next read: the five become six.
- Owner: the switch's owner (Simulation), in the window the EP picks.

**6. The Protagonist under 45% with the switches off (41.0%): as pre-set.** Combat proposes the number from QA's split: he's opened and finished by launches, and the Rival by beams. I rule on Combat's proposal.
- **Ruled 2026-12-01 on Combat's `docs/combat/protagonist-kit-number.md`: `dmgMul` 0.95 → 1.02, equal to the Rival (G), in window 4.**
  - **The cause is damage, not launches.** The "launch" rows record the *winner's* finisher kind, so they name the Rival and not a weakness. The lean is the placeholder pair from the old re-centring (0.95 against 1.02, the same health). Combat's model of that gap alone gives 39 to 43%, and he reads 41.0.
  - **Why equal and not the half step:** the pair was a stopgap for a hero who read 57 to 59%, and `launch-pair-plan.md` already says it goes at re-centring. Pillar 5 puts the fighters' differences in their kits, not in a hidden damage tilt. 1.00 would leave him at the band's floor (47 to 48%) on a number with no reason left. 1.02 rather than both at 1.00: it's one line, and it shortens matches slightly instead of lengthening them.
  - **Rows:** pooled 45 to 55% with the switches off and on. The cells are reported (model: Easy about 50, Medium about 57, Hard about 43).
    - If Medium with the switches on passes 60%, it comes back to me. That would be level play, not the fighter's number.
    - It lands with L4 300, and both shorten matches, so QA checks Medium off's p10 stays at 300 s or more. If it doesn't, L4 goes back to 275 and this stays.
  - **Owners:** Narrative's file (`data/fighters/PROTAGONIST/fighter.json`), one grant line, parked by Combat. Simulation re-certifies the golden.

**7. QA's 5c rows after GW1a (2026-12-02; World's trace, `docs/world/runs/bounce-5c/`): both rows re-set, no lever.** Both drifts come from my two rulings that landed together on 20 November: the one energy model, and `contact.json` `settle` (Orb's "digs or stops"). They're the rulings working, not faults.
- **(1) `5c.bounces`: re-set.** `settle` caps ground bounces at 0, 0, 1 and 1 by tier, so about one a bounced journey is what was ruled. The 1.2 to 2.0 band was written for the old quota.
  - **The new row:** ground bounces never exceed `settle`'s cap for the sender's tier (0 cases), and bounces a bounced journey (any surface) are 1.0 to 1.3 (G).
- **(2) `5c.firstContacts`: accepted, and the row is re-set by tier.** "Digs or stops" is about how a journey *ends*, not what it touches first. A power arrival at tiers 3 and 4 may take its one bounce first and then dig. That's pillar 4, the heavy hit bouncing off the planet.
  - **The new row:**
    - at tiers 1 and 2, no first contact is a ground bounce (0 cases);
    - every journey ends dug in or stopped, never on a bounce past the cap (0 cases);
    - the skid, bounce and slam mix is reported by tier, with no band on the ratio.
  - **Not the skid-band lever:** tuning `contact.json`'s skid bands to restore a ratio would aim the one physics model at a count, not at a feel Orb named.
  - **Pre-set:** World's skid-band lever (golden, window 5 or later) comes in only if tiers 1 and 2 show ground-bounce first contacts.
- **QA's rows that change:** `5c.bounces` (the cap row plus 1.0 to 1.3) and `5c.firstContacts` (the three tier rows above). The untraced drift from 1.88 before GW1a isn't chased: the rows are now set from the rulings, not from the old tree.
- **Follow-up (2026-12-02, QA's heads-up): a fault, and the energy model takes `settle`'s tier cap.** On main, `contact.gd`'s `_bounceCap` returns `power.json` `maxTerrainBounces` (1) at every tier under the energy model, so tiers 1 and 2 can bounce once. The two rulings were meant to stack, not for one to replace the other.
  - **The fix:** the cap is the lower of the two: `min(maxTerrainBounces, settle[tier])`, so 0, 0, 1 and 1. It's golden-moving, window 5. The owner is `contact.gd`'s (World), with Simulation re-certifying.
  - **Why:** "digs or stops" at low tiers is Orb's first-play word. Low tiers landing dead and high tiers bouncing is how escalation reads (pillar 4). The energy model unified the physics; it was never meant to lift that.
  - **The rows stand as written,** including "tiers 1 and 2: no first contact is a ground bounce". Until the fix lands, both are expected to fail on main. QA reports them as this known fault, not a new one.
  - **QA's records-tool fix** (journey endings read as "" since 2026-10-18): `5c.capped`, tumble, slam and wall are re-read with the fixed tool before any ruling uses them. If an earlier ruling of mine leaned on those rows, QA names it and I re-check it.
- **The ending bands, read true (2026-12-02, `docs/qa/readings/5c-rows-2026-12-02.md`): read again after World's cap fix, then as below.**
  - **Where they came from:** both bands are from the landing rulings of 2 and 17 October (`balance-targets.md`), not from the buggy 0. Slams were already at 25% then, waiting on Encounter's UPPERCUT lever (more forward carry, so the fall lands under 70 degrees), which was never measured because the tool read 0 from 18 October. Both bands also predate `settle` (20 November), which moves endings into stops and digs by design.
  - **Halted, 61.3% of ground endings (40 to 60): re-set to 40 to 65%, still the largest class.** `settle`'s "stops" add halts on purpose. The ceiling was there so walls and slams still happen, and 65 keeps them.
  - **Slam, 26.5% (8 to 18): the band holds for now, and a tier row is added:** the slam share at tiers 3 and 4 is at least that at tiers 1 and 2. Heavier hits crater more (pillar 4), and low tiers don't dent the planet (P3).
    - Today's first contacts run the other way: slams are 26 and 25% at tiers 1 and 2, against 20 and 18% at tiers 3 and 4. Low-tier sends fall too steeply.
    - **The lever is the old one: Encounter's UPPERCUT forward carry,** aimed at tier 1 and 2 sends, read after the cap fix.
    - If the tier row passes and only the overall share is high, it comes back to me. A dig is one of Orb's two endings, so the band may move then, not before.
  - **The skid-band pre-set doesn't apply.** Its trigger is met on its words (150 of 326), but the cause is the cap fault. With the cap at 0, a ground-bounce first contact at tiers 1 and 2 can't happen, so one after the fix would be a new fault, not the skid lever's cue.
- **World's cap fix (parked for window 5; 179 → 1 of 1,076 over the cap): the tier is the contact tier, and the bounced band is re-set.**
  - **Contact tier, as built.** A sender who tiers up mid-flight lands with his new power. The player sees the transformation and then the heavier landing, which reads right, and it needs no new fighter-state field. QA's rows count the tier at contact, the same way.
  - **`5c.bounced` (16.1% against 20 to 40%) is `settle`'s to re-set:** tiers 1 and 2 can't bounce off the ground at all now, so a share of all launches has to fall.
    - The band now reads **20 to 40% of launches at tiers 3 and 4** (G), the launches that can bounce.
    - Tiers 1 and 2 are covered by the cap row (0 ground bounces).
  - **Slam (25.8%)** is read with QA after window 5, as ruled above: the tier row first.
