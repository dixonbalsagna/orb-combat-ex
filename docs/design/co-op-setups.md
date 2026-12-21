# Co-op set-ups and pay-offs

Owner: Game Design. 21 December 2026. A paper design with no code, written for the stand-in's review through the EP.

**Orb (21 December):** "one player should be able to knock an opponent into the air, then the co-op partner could opt to rush attack and ping pong the enemy back, or spike them into the ground, or alternately charge up a beam attack and fire it at the airborne enemy. lets look for opportunities for emergent co-operative attacks that can be set up from either player's ring, given an appropriate distance and a fair timing window." Orb also wants beam clashes polished, the ranged energy attacks tuned further, and "emergent, physics-driven systems that operate on derived forces with intelligent ballistic simulation for ranged attacks and airborne fighters".

## The short version

- **There is no co-op button and no co-op move.** A set-up is a state: an enemy in the air, sent by someone on your team, that a blow can still reach. The pay-offs are moves you already have: the catch, the slam and the beam. Physics decides what they do.
- **The game's job is threefold.** It makes the set-up reachable from a fair distance, it makes the set-up readable without drawing anything over the fighters, and it makes every pay-off obey forces. Those forces are the send's own speed, the striker's dive, the beam's stage and the building rule (rulings 2026-12-19 §2).
- **Most of it already half-exists in Pile-On.** Any seat can catch a juggled body, the catch sends it away from the hitter (so a partner on the far side already sends it back), and B or a down strike slams it. **What's missing** is any of the following:
  - a way to reach a set-up from further than a lunge;
  - a tell for your partner;
  - a beam that can hit an airborne body (today it passes juggled bodies);
  - an aim that leads a moving body;
  - any pay for setting up your partner.
- **First build: Pile-On, about 7M tokens, none of it waiting on the physics stack.** 2v2 follows after Simulation's cross-fight resolver. The beam struggle re-cut needs Orb's word first.

## 1. What exists today

| | Pile-On | 2v2 (two fights, `docs/design/two-v-two.md`) | Duel |
| :--- | :--- | :--- | :--- |
| **An enemy in the air** | A broken pack body, juggled (12-20 §2). It's open to a catch for 45 ticks after each send, or falling once capped (6 catches or 2.5 s, shared by all seats) | A launched fighter in the launch's flight | The same |
| **A partner's blow on it** | Any seat's blow in lunge reach (1,333 units at base) catches it, by the send table, away from the hitter's side. Each catch flies 0.85 of the one before | An outside blow lands only on an opening, with no send. The long-strike arrival sends up to ×1.25 (11-07). The pass (proposal §3.4) is parked | No partner |
| **The slam** | B or a down strike: straight down at 2,000, crater by tier. The first seat to press claims it | The planner's SLAM DOWN, for the launcher only | The same |
| **A beam on it** | **Passes through.** `beamTouch` reads only standing phases (1 to 5), so a juggled body (phase 8) is skipped | One beam touch per launch (S1 ruling 2), with the beam crossing fights by the cross rule | One beam touch per launch, as the in-air chain's finish |
| **Aim** | The beam's 15° assist, centred on where the body is now | The same | The same |
| **Pay** | The knock-out's energy, plus 2 for a slam, all to the seat that finished it | | |

## 2. The set-up: distance, bearing and a fair window

**The window is the one that exists.**
- In Pile-On it's 45 ticks after each send, re-armed by every catch. The juggle's cap (6 catches or 2.5 s) and the ceiling (1 bh above the break) are shared by both seats, so two players can't keep a body up forever between them.
- In 2v2 and a duel it's the launch's flight, until the body lands or recovers.

**The reach comes from the rush's own flight, not from a number we pick.**
- **The rush reach** is how far your own flight covers before the window closes, met on the body's known path. Simulation works it out from flight's own ramp: about 1,000 units a second on the first tick, flat out by tick 12.
- At base that's about 30 bh for a fresh window. It grows with power's flat-out speed, and it shrinks as the window runs down. Pillar 3 holds: if you can get there in time, the attack closes the gap.
- Inside the lunge's reach, today's lunge is unchanged.
- **The rush meets the body on its path; it doesn't chase where it is.** It flies flat out at the solved meeting point and steers each tick within flight's own turn, as a player steering would. A juggled body's path is exact (the core's arc and its pace), and a launched fighter's is the launch's flight plan.

**The window is judged at the press.**
- A press inside the window whose solved meeting comes before the body comes down claims the catch. It's held while the rush flies, as today's slam claim is (`T_JC`).
- If someone else sends the body first, the rush meets it on its new path if its flight can. If not, it ends as the long strike's whiff: carried past for about 1 s.
- **A claim never blocks your partner.** Their catch still lands, and your rush adapts.

**Bearing decides the pay-off's line.** There's no menu.

| Where you are, from the body | What your blow does |
| :--- | :--- |
| The other side from the setter | **Back:** the ping-pong. Today's catch already sends away from the hitter's side |
| The same side, behind it | **On:** a relay that carries it further along |
| Above it | **The spike:** B or a down strike (§3.2) |
| Below it | **Up:** an up strike. s05 still turns a rising blow after a rising blow along the line, so two players can't stack lifts |

**You only go at a set-up you point at.** A press goes to a set-up body only if it's already your target or your stick points at it within the 20° cone (Orb, 12-07: no surprise targets). A set-up never pulls your press off the body in front of you.

**From either player's ring** (rulings 2026-12-19 §9.7):
- **Both locked** (the default, one shared ring): every pay-off works from either player.
- **Two rings:** the beam pay-off works already, because shots and beams cross rings. The rush and the spike need the body on your ring.
  - In the first cut, a tap of Up joins the rings.
  - **Later: the rush hand-over.** A rush at a set-up on your partner's ring, while your true distance is inside the rush reach, carries you onto their ring at the meeting. §9.7's "a hand-over where the lines run close", with no jump you can see, because your true place never jumps.

## 3. The three pay-offs

### 3.1 Rush and ping-pong

**In Pile-On: today's catch, now in reach.**
- The path keeps 12-20 §3's distance rules: weight's distance, its rise, and 0.85 per catch.
- **The closing speed sets how the hit feels, not where the body goes.** Meeting the body head-on at speed earns a longer hit-stop, a heavier sound layer, a stronger rumble and more shake. Combat and Audio set the curve.
- Why the path doesn't change: the pinball is what Orb liked, and its arcs are tuned to the ceiling and the camera.

**In 2v2: the pass, now with the blow's own send.** This re-rules the proposal's parked §3.4.
- **The body keeps the share of its energy that lies along the new line:** E × (1 + cos θ) ÷ 2, where θ is the angle between its flight and the new line.
- **Your blow adds its own send along that line.** You paid for it with your press and your flight, so it's not unpaid force.
- **The share it loses is the impact:** hurt by the closing speed, capped in data.
- **So head-on back is a hard hit,** and it flies back at your blow's speed. Along its way, it's carried further.
- **The line comes from your stick.** A neutral stick sends it away from your side.
- **Its speed out never passes the launch ladder's top for your tier.**
- **One partner pay-off per launch,** by the team limit's "one meeting per flight". That's what keeps it fair on a fighter: the setter's launch plus one partner pay-off, never a loop.

### 3.2 The spike

**The slam's line follows the striker.**
- It's down, within the slam's 20° cone (`horde.json` `slam.coneDeg`), tilted away from the striker's side. From above it's straight down. From the side it's down and away.
- Today it's always straight down, whoever hits it.

**A dive hits harder.**
- The striker's own speed along the slam's line at contact adds to the slam's 2,000, capped at flat out (3,500).
- So a partner who dives in from high spikes harder than one who taps it from beside it.
- **It meets a roof by the one rule** (12-21 §1). A dive spike at 2,800 has energy about 9.7, so it goes through a low tower's roof (strength 5), where a plain slam embeds.
- **Its crater is a pack landing by the slammer's tier** (12-21 §1).

**In 2v2,** a partner's spike on a launched enemy drives it down to a bury or a crater, and the launch ends. It's the one partner pay-off for that launch.

### 3.3 The beam at the airborne body

**In Pile-On, a beam touches a juggled body.** Today it passes.
- One touch per body per beam, as for a standing body.
- **It ends the juggle.** The body is sent along the beam's line at the beam's push and is down where it lands, with no ground window.
- **The push grows with the stage.** First value: the heavy send's speed times the stage, capped at the slam's 2,000. That's about 400 at stage 1 and about 1,600 at stage 4. From stage 4 a beamed body crosses the 1,500 line, so it can embed in a tower or crash through by the one rule. Combat owns the numbers.
- **It pays as a slam.**

**The aim leads; the beam doesn't home.**
- **At the fire, the 15° assist is centred on the solved meeting point:** the first tick at which the body's known path is where the beam's front gets to. The front's speed is 6,000 plus 2,400 a stage.
- **The solve walks the path tick by tick** and stops at the beam's reach time. That's float64 and deterministic, like the core's own landing read.
- **The beam then flies straight.** If someone sends the body again after the fire, the beam misses, honestly.
- **What the lead is worth:**
  - a stage-1 beam at 30 bh takes about 0.37 s to arrive;
  - a juggled body moves about 1.5 bh in that time, about the whole width a stage-1 beam touches (its half-width 70 plus the body's 40), so today's assist, centred on where the body is, grazes it at the edge or misses;
  - a launched fighter moves about 9 to 17 bh, so without the lead a beam at a launch almost always misses.
- **The path it reads:** a juggled body's arc and pace; a launched fighter's flight plan; a free body's current velocity (as the shot lead does).
- **Nothing is drawn:** no aim line or mark over the fighters (Orb, 10-18). The lead lives in the assist.

**The co-op shape:** one player keeps the body up while the other charges. Stage 1 needs at least 12 ticks of charge plus the 6-tick fire, so a partner who starts charging at the break has a beam ready inside the first window. A higher stage needs the juggler to keep the body up longer, and the 2.5 s cap bounds how high that goes. Combat reads which stage a partner can reach inside a 6-catch juggle.

**In 2v2,** the partner's beam on a launched enemy is that launch's one beam touch (S1 ruling 2), and it crosses fights by the cross rule. The solve reads the flight plan from the other fight, in fixed fight order, and allows for a read that's 0 or 1 tick old.

### 3.4 What a set-up pays

- **A co-op finish pays both seats.** When a different seat finishes a body that one seat broke:
  - the finisher takes the knock-out's energy;
  - the slam bonus (2), for a slam or a beam finish, goes to the breaker instead of the finisher.
- So the total is the same as today, and setting up your partner is never a loss. "The fun is the pay" (12-20 §2) still holds.

## 4. The director and the camera

- **The director reads a co-op chain and doesn't steer one.** A chain is hits on one airborne body by both seats inside its windows.
  - The debug feed gets a line, for example "CO-OP: P1 break, P2 catch (back), P1 slam".
  - QA counts chains.
  - Nothing aims bodies at partners in Pile-On. In 2v2, the proposal's relay term (§3.2, a small score for landing near your partner, where the stick's vote wins) is the one nudge. It's off while it's two on one.
- **The tell: sound and rumble, never a mark.**
  - When your partner's send leaves a set-up inside your rush reach, your pad gives one short tick (Controls), and a "set" sound plays from the body's place (Audio).
  - There's no tell when you're out of reach, so it never invites you to something you can't make.
  - Accessibility reads it, and it needs a route with only one of sound or rumble.
- **The voice lines (Narrative):**
  - the setter's call when the set-up opens with the partner in reach ("Yours!");
  - the payer's when they claim it ("Got it!");
  - both under the bark rate limits.
- **The camera:** a shared picture already frames a juggle as a launch, with no cut, and the co-op chain is the same picture.
  - On a split, you see your partner's half.
  - The partner inset needs no new row. Its "slam ending a 5+ catch juggle" already catches a big co-op finish, and it's held back when the moment is in your own picture, which a co-op chain almost always is.
- **Hit-stop:** a pay-off's hold holds only the payer and the body where holds are per body, so the other seat's own blow isn't frozen by it.

## 5. Modes and online

- **Pile-On** (the first build): all three pay-offs on a shared ring. On two rings, the beam works first, and the rush and spike follow with the hand-over (§2).
- **2v2:** the pay-offs are outside moves on a launched enemy: the rush (by the arrival's rules), the pass with your own send, the spike and the beam. The team limits all stay.
  - **The computer partner** pays off your set-ups at its level's rate by the same solve, as it fires back at beams (`aiFireBack`).
  - It needs Simulation's cross-fight resolver and a published flight plan (§7).
- **Duel:** no partner, so nothing changes. Your own beam on your own launched rival gains the lead.
- **Online and rollback:**
  - Everything is in the sim: float64, keyed draws, from both seats' inputs.
  - **No new input bits.** The rush is the press at a target, the spike is B or the stick down, and the beam is RB and the stick.
  - The claim, the rush's meeting point and the windows are hashed seat and body fields.
  - The presser's own cues may play on predicted ticks for feel. The tell, the bark and the inset play on confirmed ticks only (12-20 §8).
  - Netcode's row: a co-op chain survives a late partner input in `rollback_check`.

## 6. The beam clash: today, and what should change

**Today:**

| | What happens |
| :--- | :--- |
| **Duel** (the beam-in-space trial in Orb's build) | **How it starts:** two fronts meet, or a front meets a lit beam. **The point** starts in the middle plus power's head start. **The pulses:** 8 of 30 ticks, after a 2-pulse count-in. Holding pushes 0.03 a pulse, and a press on the beat surges. **The ends:** overwhelm; a time-out loss (half the other beam); an even struggle detonates. **The computer** fires back at its level's rate. **The beat panel** shows for the first three struggles |
| **Pile-On** | **None.** Partners' beams never meet as foes, and the pack has no beam |
| **2v2** | **Two fighters only.** A third fighter's shots are eaten, and their beam does nothing to the point. On two rings, beams pass through each other |

**What should change: a proposal, with the big step needing Orb's word.**

1. **Pushes, not points.**
   - Each beam pushes the knot along its own line with its stage's power and its power level. The knot moves by the difference.
   - Holding drains ki at the stage's rate. Empty, your push falls to a floor and your beam visibly thins.
   - The beat stays as the skill: a press on the beat raises your push for the surge's ticks.
   - You can read who's winning and by how much from the knot's speed. Today the point moves in steps.
2. **Aim matters.**
   - Your stick angles your beam. Off the line, your push along it falls (the cosine), and the knot is shoved sideways.
   - **Past 40° off, the beams glance instead of locking,** the same glance line as buildings. The weaker beam is deflected along the stronger one's push and carves where it goes.
3. **The knot holds what both beams feed it, and bursts where it stands.**
   - It bursts when the struggle ends: an overwhelm, a let-go or empty ki.
   - The burst is sized by what the knot holds, so a struggle lost close to you costs more, and one won close to them pays more.
   - An even end still detonates in the middle, the set piece, now sized.
   - This replaces the flat "half the other beam".
4. **Co-op in the clash.**
   - A partner's beam into the knot adds its push along its own line. Two beams from two angles push the knot along their sum.
   - That's the Unison line as physics rather than a struggle of three.
   - It waits on Orb's pick of the Unison line (open since 11-07) and on Legal's near-fusion row (RL-249 (5)).
5. **Pile-On is unchanged** until the pack has beams. An elite with a beam would struggle by the same law.

## 7. Ranged energy attacks: what to tune next

**Today** (trials in Orb's build, `ballistic-shots.md` and `beam-physics.md`):
- Seekers turn 3° a tick (the charged shot 2°) and steer for 0.7 of the lead.
- Lobs fly real arcs, and ground and buildings stop shots.
- Beams fly at 6,000 plus 2,400 a stage, reach 72 to 136 bh and have the 15° assist.

**The tuning, for co-op and for everyone:**
- **Shots solve on known paths.** A seeker steering for a juggled or launched body steers for the point on its known path, not 0.7 of a straight-line lead. A free body keeps `leadShare` 0.7, so the timed-sidestep rows don't move.
- **Ranged mustn't take over the pinball.** A bolt already catches as a light and a charged shot as a medium (`horde.gd`), and each catch re-arms the window. Read the share of catches made by shots. If shots carry most juggles, the lever is a shot's catch flying 0.5 of a blow's distance, so they keep a body up but blows move it.
- **Beam reliability** (N2: damage per beam at least the baseline's, no-damage beams at most 15% on Easy and 25% on Medium) is re-read with the lead. Beams at airborne bodies get their own row (§9).
- **What's never touched:** the assist past 15°, a tap window, and any homing beam.

## 8. The pieces: owners, sizes and what waits

Sizes are rough, about 1M tokens a session with its gates.

| # | Piece | Owners | Size | Waits on |
| ---: | :--- | :--- | ---: | :--- |
| 1 | A beam touches a juggled body: send by stage, down, pays as a slam | Encounter (`beamTouch`), Combat (numbers) | 1M | Nothing. Buildings follow the meet when it lands |
| 2 | **The lead solve:** one shared path-meeting read in `sim/core`, used by the beam's assist and the seekers | Simulation, Encounter (beam aim) | 1.5M | Nothing for juggled bodies. Launched fighters wait on the flight plan (row 8) |
| 3 | **The co-op rush:** reach from the window, the meeting, the claim | Encounter, Simulation (the flight to a meeting) | 2M | Nothing |
| 4 | **The spike's line and dive speed** | Simulation (`juggle.gd` slam), Encounter | 1M | The meet (Simulation's projectiles park) for roofs and towers; it works without |
| 5 | **The tell:** rumble, sound and barks | Controls, Audio, Narrative, Accessibility | 1M | Nothing |
| 6 | Pay for both seats, the feed line and QA's counters | Encounter, QA | 0.5M | Nothing |
| 7 | **2v2 pay-offs:** the rush across fights, the pass with your own send, the spike, the beam's lead from the other fight | Simulation (cross-fight resolver, about 1.5M), Encounter 1.5M, QA 1M | 4M | **The physics stack:** Simulation's resolver, the flight plan (row 8), the meet, and the body clock (11-07) |
| 8 | **The flight plan published:** a launched fighter's path, readable by the solve | Simulation | 1M | The walls and the meet: the plan must know where a building stops the body |
| 9 | **The rush hand-over across rings** | Simulation | 1.5M | The rings' first cut |
| 10 | **The struggle as pushes** (§6, 1 to 3) | Encounter 2.5M, Combat, VFX, Audio and UI 1M | 3.5M | **Orb's word.** No physics wait |
| 11 | **Co-op beams in the knot** (§6, 4) | Encounter, Simulation | 1.5M | Row 10, Orb's Unison pick, Legal |
| 12 | Ranged tuning reads (§7) | QA, Combat | 1M | Row 2 |

**Order:**
1. **Pile-On: rows 1 to 6, about 7M.** Orb plays it.
2. **The clash, row 10,** once Orb says yes.
3. **2v2, rows 7 and 8,** after the physics stack (Simulation's walls, projectiles and meet, then the resolver).
4. **Rows 9 and 11 last.**

**Switch:** `coop.enabled` in `horde.json` for rows 1 to 6, off on main, with a trial row so Orb's build can turn it on.

## 9. QA's rows

Pile-On, two pads, Orb's state with `coop.enabled` on:
- Co-op chains a run, and the longest, reported.
- Catches past the shared cap: 0. Rises above the ceiling: 0.
- Rushes pressed inside the window whose meeting came before the body came down, that missed with no other seat's send in between: 0.
- Presses that went to a set-up the stick didn't point at and that wasn't the target: 0.
- **Beams at juggled bodies:** with the stick within one direction of the body, at least 70 in 100 touch at stage 1 from 20 to 40 bh.
- **The same with today's assist,** for comparison: reported.
- Beams that turned after the fire: 0.
- Spikes: the line is within 20° of down and away from the striker. Dive spikes through a low tower's roof, reported.
- Tells fired with the partner out of reach: 0. Tells on unconfirmed ticks online: 0.
- The share of catches made by shots, reported.
- Co-op finishes that paid the breaker nothing: 0.
- `rollback_check`: a co-op chain across a late input, same result on both PCs.

## 10. Rulings this changes

- **12-20 §5, Pile-On beams:** a beam now touches a juggled body (§3.3).
- **12-20 §2, the slam:** its line follows the striker, and a dive adds speed (§3.2).
- **`two-v-two.md`, "No send, no knock-back" from outside, and "no pass at first":** a partner's pay-off on a launched enemy sends, once per launch (§3.1).
- **The beam's assist:** centred on the solved meeting point rather than the body's place, everywhere (§3.3).

## 11. For Orb (one at a time, through the EP)

1. **The beam struggle as pushes.** "In a beam clash, should the knot move by how hard each beam pushes, with your stick's angle able to deflect the other beam and the knot bursting where it stands when the clash ends? Or keep today's beat-pressing struggle and only make it easier to read?"
2. **Later, with row 11:** "Should two partners' beams add together in a clash, pushing the knot along their combined line?" That's the Unison pick, open since November.
