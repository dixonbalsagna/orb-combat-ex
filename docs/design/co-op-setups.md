# Co-op set-ups and pay-offs, beam clash polish, ranged tuning

Owner: Game Design. 21 December 2026. A paper design with no code. **Re-cut the same day on the stand-in's review** (`docs/ep/proposals/coop-setups-and-ranged-feel.md`, backed by the EP) and on Encounter's facts from the build (790c2477d, Orb's state). **Third cut, also the same day,** on the stand-in's review of the first draft (`docs/ep/reviews/co-op-setups-review-2026-12-21.md`), the EP's go and Netcode's figures. **Orb's own answers the same evening** (`docs/ep/reviews/orb-coop-feel-answers-2026-12-21.md`) are folded in: the spear tackle, curving shots, crossed beams, prompts, showboating, and game speed before slow motion. **Fourth cut:** Orb's clash answer (straight and head-on, and clashes that happen). **Fifth cut:** five taste fixes from the stand-in's second look, backed by the EP. **Sixth cut:** Part B's B2 on Encounter's measure (B0, `docs/director/b0-clash-misses.md`): the window is the stream, an answered stream waits at your hands, and the computer's own charging beam is its answer. **Rulings 12-21 §2** (a planned smash reaches its building) adds the set piece and its drive.

**Orb (21 December, `docs/ep/reviews/orb-lan-playtest-2026-12-20.md`):** "one player should be able to knock an opponent into the air, then the co-op partner could opt to rush attack and ping pong the enemy back, or spike them into the ground, or alternately charge up a beam attack and fire it at the airborne enemy. lets look for opportunities for emergent co-operative attacks that can be set up from either player's ring, given an appropriate distance and a fair timing window." Orb also asked for beam clash polish, further tuning of the ranged energy attacks, and "emergent, physics-driven systems that operate on derived forces with intelligent ballistic simulation for ranged attacks and airborne fighters".

Four parts, each with its own pieces: **A, co-op** (§1 to §10), **B, the beam clash** (§11 to §15), **C, ranged tuning** (§16 and §17), and **D, game speed** (§18).

## The short version

- **One rule for every flying body, and no co-op feature.** A sent body has a place, a speed and a weight (heft). Every blow, blast, beam, building and landing changes that speed by one law (§2). Nothing replaces the speed with a stored value. A co-op attack is two players' ordinary attacks meeting the same flying body.
- **Four pay-offs, all under the one rule:** the rush and return, the spike, the beam, and **the spear tackle Orb asked for by name.** That's a grab meeting a flying enemy and carrying both bodies on (§5).
- **No canned team move** unless one is really impressive or opens play nobody has thought of. That's Orb's bar.
- **One send rule wherever a flying body is struck:** the blow's own send plus a share of the striker's speed along the line, capped at the launch ladder's top for the tier. A body coming at the hitter also keeps 0.6 of its incoming speed, the same 0.6 a wall gives back. So a rush hits harder than a tap, and a rally grows until the cap or the 6th catch ends it.
- **A real pass:** a charged blow toward your partner flies a body 15 to 25 body heights for 2 to 2.5 s. A plain blow still flies today's 1 to 3 bh, so the solo pinball is unchanged.
- **The window is the flight.** A heavy or charged launch can be hit for its whole flight. From the first catch, the juggle has 6 catches or 2.5 s, as today. A planned smash is the exception: a partner's blow drives it on into its building (rulings 12-21 §2).
- **The partner learns a pass is coming without anything drawn over the fighters:**
  - the body's sound, from its side;
  - one pad tick when it comes into reach, once per body per juggle;
  - the partner pointer pulsing at the screen's edge;
  - a tasteful prompt at the screen's edge the first few times you're passed to, which can be switched off (Orb: prompts aren't banned).
  - **Your partner's action never moves your picture.** Camera follows only your own press.
- **Beam at a flying body (the EP's first question):** it's pushed along the beam's line for as long as it's in the beam. A standing body is worn first, and carried from the tick it breaks.
- **Beam first.** The beam's touch on a flying body and its lead (C2a with C6, about 2.5M) wait on nothing. The rest of the law sits beside Simulation's `SimMeet` and lands after the projectiles and walls parks. Nothing is built before Orb's notes from tonight's LAN copy.

# A. Co-op

## 1. What exists (Encounter, 790c2477d, Orb's state)

- **Either seat can catch, juggle and slam a broken body.** Its window belongs to the body: 45 ticks after each send. Reach is the lunge's, about 22 bh with power on. Sends are 1 to 3 bh, so a partner must already be within about 20 bh of the break. With `kept_target` on, the partner points the left stick at the body, within a 45° cone. No check covers a second seat's catch.
- **A beam passes juggled bodies.** `beamTouch` skips phase 8. A beam breaks a fresh body and sends it along its line. A blast carries a broken body on, as a blow.
- **No beam struggles in Pile-On.** Enemies never fire beams, and a clash needs the rival's beam, so partners' beams never struggle.
- **The numbers are solo numbers.** They're sized for one player following their own hit: sends of 1 to 3 bh, arcs mostly under half a bh, and a catch window of three quarters of a second.

## 2. One flying-body rule

**A sent body** is a broken pack body, or a launched fighter. It has a place, a velocity and a heft. Gravity is the one gravity, with a broken pack body's hang (0.6) as its own fall. **Every touch changes its velocity by one law:**

| Touch | What it does to the velocity |
| :--- | :--- |
| **A blow** (a moving bat) | **The send is the blow's own send plus a share of the striker's speed along the line** (first value 0.25, Combat's). The blow's own send is today's send table for a body at rest (its push ÷ the body's heft). **A body that was coming at the hitter also keeps 0.6 of that incoming speed,** sent back. Hit from behind or across, the send replaces its speed, as today's catch does. So a standing tap is today's catch, and a rushing return or a diving spike hits harder. **A set piece in flight** (a planned smash, rulings 12-21 §2) is driven instead: the blow adds along its line, and never replaces or turns it |
| **A blast** (a shot) | Its momentum: Δv = the shot's heft × its speed ÷ the body's heft, along the shot's line, added. Then the shot bursts |
| **A beam** (a push that lasts) | Each tick the body is inside the column: Δv = the stage's force ÷ heft, along the beam's line. A broken body is carried. A standing body is worn by its touch as today, and carried from the tick it breaks |
| **A building** | `SimMeet`, as ruled (12-19 §2). A pack body bounces back at 0.6: **the same keep as a fist,** so a tower returns a pass the way a partner does |
| **The ground** | A landing that isn't a slam opens the ground window, as today |
| **The cap** | After any touch, no body is faster than the launch ladder's top for its toucher's tier (Combat). Where the ladder has no figure, the first values are 2,500 at tiers 1 and 2, 3,000 at tier 3 and 3,500 at tier 4. Nothing leaves the planet at low power |

**The solo game doesn't move.**
- A blow's push is set so that a body at rest, of a grunt's heft, flies today's distances: a light 1 bh at 60°, a medium 2 at 42°, a heavy 3 at 30°.
- A bolt's momentum equals a light's push and a charged shot's a medium's. That's today's "a blast carries it on as a blow of its weight", now from the law.
- **Today's 0.85 a catch goes.** Head-on returns of equal blows from standing hitters grow toward 2.5 times a blow's send: ×1, 1.6, 1.96, 2.18, 2.31. The tier's cap or the 6th catch ends the rally.
- **A rush rally climbs visibly before the cap.** A whole flat-out rush (3,500) would hit a 2,500 cap on the first return, so the striker's speed counts at a share. At 0.25, heavies returned by partners who both rush run about 395, 1,510 and 2,170, then the 2,500 cap at the fourth return at tiers 1 and 2. Standing returns climb more slowly: 395, 630, 770, 860. **Combat sets the share and the caps together** so that two or three returns visibly climb before the cap.
- The up and down strikes, s05 (no rise after a rise), and the slam keep their rules. The slam is the blow law with the line pointing down (§5).

**The test: pay-offs nobody wrote.** Each of these falls out of the table with no line of its own:
- a partner's bolts keep a body up from range;
- a tower returns a pass;
- a body one player hits flies into the other's beam and is carried;
- two partners' beams crossing on one enemy push it together (Orb: "YES cross the beams");
- a high pass spiked from above makes a bigger hole than a low one;
- the rescue: knock an attacker off your partner, and your partner catches it.

## 3. The pass: a launch made for a partner

**Nothing new to press.** A pass is a charged blow (levels 2 and 3, the one ladder of 12-20 §5) or a heavy break, aimed up and toward your partner with the stick.

**Its numbers** (a grunt's heft, the hang's gravity, 45°):

| Blow | Speed | Distance | In the air | Top |
   | :--- | ---: | ---: | ---: | ---: |
| Heavy, plain | 395 | 3 bh (at 30°) | about 0.6 s | 0.4 bh |
| Charged level 2 | about 820 | **15 bh** | **1.9 s** | 3.8 bh |
| Charged level 3 | about 1,060 | **25 bh** | **2.5 s** | 6.3 bh |

Combat owns the pushes, first values as above.

**Passes may be as rare as clashes.**
- A level-2 or level-3 charge is spoiled by any blow that lands on the charger, and Pile-On's pack throws plenty.
- Orb's own sentence starts with a plain knock into the air, not a charge.
- **A plain up strike may be enough.** By today's numbers a heavy up strike hangs a body about 1.3 s and a medium about 1 s, close by (1.6 and 0.9 bh up). **Combat confirms whether that buys the partner about a second,** and whether the up strike, not the charge, is the everyday pass.
- QA counts passes tried against passes completed (§10).

**Heft decides what's worth passing, with no rule by kind.**
- Combat gives each kind a heft: fodder light, bruisers heavy, elites between.
- The same level-3 pass flies a fodder body far past a partner and a bruiser into the partner's reach.
- Fodder breaks from a light anyway, so passing it is rarely worth a charge.
- The showpiece wants a strong body: a bruiser from wave 3, or an elite. A strong single enemy for co-op is Encounter's call when it plans waves.
- **Tough enemies too.** The send rule also sends a knocked elite that isn't broken yet, so two players can pass a tough enemy before it breaks. That's Encounter's call when elites come.

**The ceiling gives way to Camera's frame.** 12-20 §2's 1 bh ceiling would flatten every pass. It becomes Camera's number: the highest a body may rise above the ground under it while both players are framed. First value 8 bh. Camera re-reads T41 with passes on.

## 4. The window is the arc, and the reach is your flight

- **A heavy or charged launch can be hit for its whole flight,** as a launch in 2v2 can. That's the real pass.
- **Except a planned smash** (a BUILDING SMASH, a roof smash or a MOUNTAINSIDE: rulings 12-21 §2). It's a set piece until it arrives. A partner's blow drives it along its line (§2), and counts as one of the 6. The window opens where it ends. The breaker's own presses don't touch it. A break aimed at your partner is a pass, never a set piece.
- **From the first catch, the juggle has 6 catches or 2.5 s,** shared by both seats. The 2.5 s counts from the first catch, not the launch, by 12-20 §2's "the juggle starts at its first catch".
- Inside that cap, a body in the air can be hit until it lands, and the 45-tick freshness goes. A landing opens the ground window as today.
- **The press closes the gap** (pillar 3).
  - Inside the lunge's reach (about 18 bh at base, 22 with power on), it's today's lunge.
  - **Beyond it, the rush:** a press at a flying body whose path your flight can meet before it lands flies flat out to the meeting point.
  - So the reach is the arc's time × your flight. A partner too far for the arc arrives late and catches it on the bounce, or misses. That's fair.
  - **The reach at the press,** flat out with power off, from flight's ramp:

    | The arc | Press on tick 0 | Tick 15 | Tick 30 |
    | :--- | ---: | ---: | ---: |
    | A 45-tick arc | about 32 bh | 20 bh | 8 bh |
    | A level-3 pass (2.5 s) | about 113 bh | 102 bh | 90 bh |

  - A person needs about a third of a second (20 ticks) to see the body, point and press. So a short arc is a close-in pay-off, and a pass is the far one. Netcode's delay (§8) takes 2 ticks on LAN and 4 to 6 online off each.
- **The rush flies to where the body will be, not where it was.** The meeting point is solved on the body's known path, and walls and roofs are in the path through `SimMeet`'s forecast. The rush steers each tick to the current meeting point within flight's own turn.
  - The point only moves when someone touches the body.
  - **Once the body is behind the rusher, the rush ends.** A rush never turns to follow a body it has missed, as a dodged seeker never comes back.
  - **If a teammate's send moved the body, the rush ends short** where it is, with no carry and no opening. The setter has to keep hitting to hold a juggle up, so that will happen often. Only a rush nobody else spoiled ends as the long strike's whiff, carried past for about 1 s.
- **Judged at the press.** A press whose meeting comes before the landing claims the catch while the rush flies, as today's slam claim does (`T_JC`). A claim never blocks your partner: their catch lands, and your rush meets the new path if it can.
- **Pointing at the body: the EP's second question.**
  - A press goes to your kept target. A flying body becomes the press's body when you point at it: **the left stick within its 45° cone, as today, or the right stick's strike toward it** (right-stick strikes are already aimed, Orb 12-18).
  - **One addition: with no body within your lunge's reach, a plain press goes to a pass sent your way,** and to nothing else. That's a body your partner sent along your pointer, within 45° (the same test that fires the tell), that your rush can meet. Never any other flying body, however near or far (Orb 12-07: no surprise targets).
  - Orb's notes from tonight's copy show whether players find the left stick. If they don't, Controls' tie-break lever (left stick picks only when you have no target) is the next step.
- **Bearing decides the line, with no menu.** From the far side, the hit goes back (the rally). From behind, it's carried on. From above, it's spiked. From below, it's an up strike.
- **From either player's ring** (12-19 §9.7):
  - On one shared ring, everything works from either player.
  - **On two rings, only the beam pay-off works at first,** because blasts and beams cross already. The rush and the spike wait for the rush hand-over (§9, C10).

## 5. Orb's four pay-offs, as the one rule

| Pay-off | What the partner presses | What the rule does |
| :--- | :--- | :--- |
| **Rush and send it back** | An attack, pointed at the flying body | The rush meets it. The blow sends it back with 0.6 of its incoming speed, plus its own send and the rusher's speed. The other player can return it again, faster |
| **Spike it into the ground** | B or the down strike, as today | The blow law along a line pointing down, within 20° (`slam.coneDeg`) and tilted away from the striker's side. At rest it goes down at 2,000, as today. **A body already falling adds its fall, and a diving striker adds their dive,** up to the cap. So a high pass spiked from above goes deeper, and through a low tower's roof by the one rule (energy about 7.7 at 2,500 against strength 5). **The crater follows the speed it arrived at, with the slammer's tier as the cap.** 12-21 §1's limits on a pack landing's blast by tier stay |
| **Beam it out of the air** | RB and the right stick, as today | **Answering the EP's first question:** a flying body on a beam's line is pushed along it while it's inside the column (§2). It's already broken, so it's carried, not broken again. A standing body is worn first and carried from its break. When the beam ends, the body flies on by the law, into whatever the beam pointed it at. **It's a sent body until it lands, inside the cap,** so a partner can meet it at the far end. That's the clay pigeon carried through a tower |
| **The spear tackle** (Orb, 21 December: "I want the grab to followup on airborne enemies, a fighter collides in a spear-tackle with an enemy launched in an arc just sounds exhilerating") | Held A, the grab's tackle (`grapple.md` §1), pointed at the flying body | The tackle flies to the meeting point as the rush does. **At contact the two bodies go on together.** The pair's speed is their momentum shared by heft: into a still body of equal heft, half the tackler's speed. The pair is capped like any send. **The carried body leads,** and it meets buildings by `SimMeet` |

**The beam's aim leads; the beam doesn't home.**
- At the fire, the 15° assist is centred on the solved meeting point: the first tick at which the body's known path is where the front gets to (6,000 plus 2,400 a stage).
- It's walked tick by tick, in float64, up to the beam's reach.
- Then the beam goes straight. If the body is touched again after the fire, the beam misses, honestly.
- **Why it's needed:** at 30 bh, a stage-1 beam takes 0.37 s. A juggled body moves about 1.5 bh in that time, about the whole width a stage-1 beam touches (half-width 70 plus the body's 40). A pass at 1,060 moves about 5 bh. So today's assist, centred on where the body is, grazes or misses.
- **Nothing is drawn.** The lead lives in the assist.
- **The co-op shape:** one player passes high, and the other charges while it flies. A level-3 pass's 2.5 s is the time a higher stage needs. The two of them made that time together.

**The spear tackle's rules,** from the carry's (`grapple.md` §3 and §4):
- **It ends on the tackler's stick, at the carry's 90-tick cap, or at the first surface.**
  - **The stick:** down is a spike, by the send rule with the pair's speed as the striker's; across or up is a send.
  - **A building:** the carried body meets it by `SimMeet`, and the tackler stops at the face, as a fighter's own movement does (12-19 §1).
  - **The ground:** both end in the crater, sized by arrival speed. A pack body is down; a fighter is staggered for 24 ticks.
- It counts as one of the 6 catches. The grab's 90-tick lockout, shared by every grab, applies.
- **A fighter as the victim keeps the carry's ways out:** A on the carry's pulse, the tech (A within 8 ticks), and §6's guard and burst.
- **Legal's g03 holds:** the carried body is in view every tick and moves no more than 3 bh a tick. Flat out, the pair moves about half a bh a tick.
- **Pile-On has no grab today.** Controls checks what A does there now, and held A at a flying body becomes the tackle without changing anything else.
- **In a duel,** held A at your own launched rival is the same tackle, as a follow-up. Combat checks it beside the chase.

**Crossing beams on one enemy** (Orb: "YES cross the beams"). Two partners' beams on one body push it together by the law, which C2b builds. Any picture of the two beams as one, and any name for it, wait on Legal's near-fusion row (RL-249 (5)). Orb answered about one enemy hit by both beams, not a clash of three (B5).

**Showboating** (Orb: "more flashy rallies, more showboating, this will be very good under rule of cool").
- A rally's picture and sound grow with its speed: VFX's trail and impact by speed, and Audio's hits climbing.
- A rally of four returns or more is a show-off for the partner inset (weight 2) and a chance for a bark.
- No slow motion (Part D).

**What a set-up pays.** When one seat breaks a body and the other puts it down:
- the finisher keeps today's pay: the knock-out's energy, plus 2 for a slam;
- the breaker also takes 2.
- So a co-op finish pays 2 more than a solo one. Setting up your partner is worth trying, not only fair.

## 6. A real fighter as the victim: the way out first

This covers 2v2 and, later, a strong single enemy who is a fighter.
- **From the top of the launch, the launched fighter can guard and burst.**
  - The guard halves a pay-off's hurt and its Δv.
  - The burst (30 ki, its 8 s wait) breaks the launch and shoves everyone near, so a rushing partner is thrown off.
  - This re-rules `control-rules.md`'s "not during a launch" for a launch with a second enemy within rush reach. A 1v1's own chain is unchanged.
- **So the setter's launch buys the rising half, and after the top the victim decides.** The partner either arrives before the top or bets the victim is short of ki.
- **One partner pay-off per launch on a fighter,** by the team limit's "one meeting per flight". The beam's one touch per launch (S1 ruling 2) is that pay-off when it's a beam.
- Pack bodies have no way out, and they don't need one. The tier's cap and the 6 catches end their rallies.

## 7. Knowing a pass is coming: Audio, Controls, UI, Camera, Narrative

Nothing is drawn on or over the fighters, any prompt sits at the screen's edge and can be switched off, and the world doesn't slow.

| Who | The piece |
| :--- | :--- |
| **Audio** | **The body's sound, panned to its side:** a whoosh at the send by its speed, and a whistle in flight that grows as it comes into your reach. The rally's hits climb in weight with the closing speed |
| **Controls** | **One pad tick when a body your partner sent comes into your reach, once per body per juggle,** so a juggle near you doesn't chatter. **It's quieter while you're in a blow of your own,** and a pattern clearly different from the target tap. **None when it can't reach you,** so nothing invites you to what you can't make |
| **UI** | **The partner pointer** at the screen's edge pulses once when your partner sends a body your way (along the pointer within 45°). The passer aims along their own pointer to pass. **A tasteful prompt, switchable off** (Orb, 21 December: "has to be done tastefully, with option to turn off"): the pay-off's button glyph beside the partner pointer at the screen's edge, once per body per juggle, never on or over a fighter. **It shows the first few times a player is passed to (first value 3), then stops.** The Options switch "Co-op hints" brings it back for good or turns it off. **No fade:** it appears and goes in one tick, as the beat panel does. Accessibility and Legal read it |
| **Camera** | **Your partner's action never moves your picture** (Orb called that untenable). It eases toward a body only once **you** have pressed to claim it, as it frames any lunge of yours. The tell stays sound, rumble and the pointer. On one screen, the shared picture already frames the body and both players. The partner inset (12-20 §8) gains one row: the passer sees the pay-off when it isn't in their picture (show-off, weight 2), under the inset's waits. **A body landing outside both pictures is Camera's call.** Game Design's wish: the last toucher sees it land, through the inset if it leaves their picture, and no picture is pulled off its own player's fight |
| **Narrative** | A call from the setter when a pass leaves with the partner in reach, and one from the payer on the claim, under the bark limits. **Narrative writes the lines under the voice rules;** none is written here |
| **Accessibility** | Reads that each tell has a route with only sound or only rumble, and that the pointer's pulse is still under Reduce flashing (on by default) |

## 8. Online

- Everything is in the sim: float64, keyed, from both seats' inputs. **No new input bits.**
- The claim, the rush's meeting point and every body's velocity are hashed.
- The tells, the barks and the inset play on confirmed ticks only. The presser's own hit may play on predicted ticks for feel.
- **The shortest catch window must be at least four times the delay plus the confirm lag.**
  - **Netcode's figures** (`docs/net/light-delay.md`, `docs/net/confirmed-moments.md`): input delay 2 ticks on a home LAN, and 2 online up to about 120 ms (3 on a Light copy at 80 ms and up), capped at 8. Confirmed ticks trail by 0 on LAN, about 2 (at most 4) at 120 ms and about 10 (at most 14) at 400 ms, and never more than 20.
  - **So a press reaches the partner's confirmed ticks** in 2 ticks on LAN, about 4 (at most 6) online, and 28 at the ceiling.
  - The shortest window in the design is a plain light's arc, about 0.66 s (40 ticks; the hang holds every send at least 40). Four times the delay is 8 ticks on LAN and 24 online, so the rule is met. Only at the 400 ms ceiling does a short arc fall inside it. A pass (1.9 to 2.5 s) never does.
- Netcode's row: a rally and a pass survive a late partner input in `rollback_check`.

## 9. Co-op pieces: owners, sizes and what waits

Sizes are rough, about 1M tokens a session with its gates.

| # | Piece | Owners | Size | Waits on |
| ---: | :--- | :--- | ---: | :--- |
| C1 | **The one flying-body law:** blows as moving bats, shots' momentum, beams' push, the cap. At rest it equals today's numbers, beside `SimMeet` | Simulation 2.5M, Combat 0.5M (pushes, heft, caps) | 3M | **The projectiles and walls parks landing** |
| C2a | **A beam touches a flying body:** one send along the beam's line by the send rule, and it's a sent body until it lands | Encounter (`beamTouch`) | 1M | **Nothing** |
| C2b | The beam's push for each tick in the column, and a standing body carried from its break | Encounter | 0.5M | C1 |
| C3 | The window is the flight: a heavy or charged launch hittable for its whole flight, the 2.5 s from the first catch, the freshness gone, and the ceiling Camera's. The drive on a set piece (rulings 12-21 §2) | Encounter 0.5M, Camera 0.5M (T41 re-read) | 1M | C1 |
| C4 | Pass pushes for the charged levels, and heft by kind | Combat | 1M | C1 |
| C5 | **The rush:** the meeting point, the claim, the reach, the press rules of §4 | Encounter 1.5M, Simulation 0.5M (the meeting solve) | 2M | C1 |
| C6 | **The lead solve,** shared: the beam's assist, and seekers on known paths (§17) | Simulation 1M, Encounter 0.5M | 1.5M | Nothing, for pack bodies |
| C7 | **The tells** (§7), the edge prompt and its switch, and the rally's showboating | Audio, Controls, UI, Camera, Narrative, Accessibility, VFX | 3M | C5, for "in reach" |
| C8 | Pay for both seats, the feed line ("CO-OP: P1 pass, P2 return, P1 spike") and QA's counters | Encounter, QA | 0.5M | Nothing |
| C9 | **2v2:** the law across fights, the way out (§6), one pay-off per launch, the flight plan published | Simulation 2.5M (resolver, flight plan), Encounter 1.5M, Combat 0.5M, QA 1M | 5.5M | **The physics stack and Simulation's cross-fight resolver,** and the body clock (11-07) |
| C10 | The rush hand-over across rings | Simulation | 1.5M | The rings' first cut |
| C11 | **The spear tackle:** held A meets a flying body, the pair is carried on, and its ends (§5) | Encounter 1M, Simulation 1M (the pair's flight with `SimMeet`), Combat 0.5M, Animation 0.5M, Controls (A in Pile-On) | 3M | C1, and C5's meeting solve |

**Order** (nothing before Orb's notes from tonight's LAN copy):
1. **The beam first: C2a with C6, about 2.5M.** It's the one pay-off Orb named that doesn't exist at all. C8 goes beside it.
2. **The rush and the rest** once the send rule is settled and C1 lands after the physics stack: C2b, C3 to C5, C7 and C11. Pile-On is about 16M in all with the tackle. The pass's numbers (C4) follow the game-speed pass (Part D).
3. Then C9, then C10.

**Switch:** `coop.enabled` in `horde.json` for C2a, C2b, C3 to C5, C7 and C8, off on main, with a trial row so Orb's build can turn it on. C1's law sits behind `SimMeet`'s own switch, and its at-rest equality is gated byte for byte.

**Risk, Camera's concern:** the send rule changes the arcs Camera tuned (T41 and the ceiling). Camera re-reads them before the rush (C5) is built.

## 10. Co-op QA rows, and rulings it changes

**QA**, Pile-On, two pads, Orb's state with the coop switch on:
- with the switch off, or a lone body at rest hit once, every send flies today's distance, byte for byte (the solo pinball unchanged);
- rallies a run and the longest, reported; returns faster than the one before, reported; speeds over the toucher's tier cap, 0;
- **passes tried against passes completed:** charges (level 2 or 3) and up strikes started toward a partner, against those that landed inside the partner's reach, reported; charges spoiled by a landed blow, reported;
- your picture moving for a body you hadn't claimed, 0;
- rushes that missed with no other touch on the body since the press, 0; rushes that turned after the body passed them, 0; rushes spoiled by a teammate's send that carried past or left an opening, 0;
- presses that went to a body the player hadn't pointed at, wasn't their target, and wasn't a pass sent their way (along their pointer within 45°), 0;
- beams at flying bodies with the stick within one direction: at least 70 in 100 touch at stage 1 from 20 to 40 bh, with today's assist reported beside it; beams that turned after the fire, 0;
- spikes through a low tower's roof, reported; spike lines more than 20° off down or toward the striker, 0; slam craters against arrival speed, reported, and over the tier's cap, 0;
- tackles a run, reported; pairs over the cap, 0; a carried body out of view or moving more than 3 bh a tick, 0 (g03); grabs inside the 90-tick lockout, 0;
- prompts shown with "Co-op hints" off, 0; prompts on or over a fighter, 0; prompts after a player's third pass with the switch at its default, 0;
- tells with the partner out of reach, 0; tells on unconfirmed ticks online, 0; more than one tell per body per juggle, 0;
- co-op finishes that didn't pay 2 more than a solo one, 0;
- `rollback_check`: a rally across a late input, the same on both PCs.

**Rulings it changes:**
- 12-20 §2: the catch window (the freshness goes, the 2.5 s counts from the first catch), the ceiling, the slam's line, and the 0.85 goes;
- 12-21 §1: a slam's crater follows its arrival speed, with the tier as the cap;
- 12-21 §2: a set piece shut to catches becomes one a partner's blow drives along its line;
- 12-20 §3: distances become the at-rest case of the law;
- 12-20 §5: beams push flying bodies;
- `two-v-two.md`'s "no send from outside" and "no pass at first": one pay-off per launch;
- `control-rules.md`: the burst during a launch, in 2v2 only;
- the assist's centre, everywhere;
- `grapple.md`: the tackle meets a flying body, and the pair is carried by shared momentum.

# B. The beam clash (its own job)

**Orb, 21 December, on the clash:** "beam struggles are pretty rare in the current version just because of the timing, while a deflect could be cool, I'd prefer to keep them straightforward and dramatic. satisfying, dramatic, direct beam confrontations should be what we're aiming to provide players with."

So the clash stays **straight and head-on,** with no deflect and no glance. The first goal is new: **clashes have to happen.**

## 11. What a clash is today, and why it's rare

| | What happens |
| :--- | :--- |
| **Duel** (the beam-in-space trial in Orb's build) | **How it starts:** two fronts meet, or a front meets a lit beam (`litMeets`), aimed within 15° of head-on, with the two lines overlapping. **The point** starts in the middle plus power's head start. **The pulses:** 8 of 30 ticks, after a 2-pulse count-in. Holding pushes 0.03 a pulse, and a press on the beat surges. **The ends:** overwhelm; a time-out loss (half the other beam); an even one detonates. **The computer** fires back 30 to 40% of the time. **The beat panel** shows for the first three struggles |
| **Pile-On** | **None.** The pack has no beam, and partners' beams never meet as foes |
| **2v2** | **Two fighters only.** On two rings, beams pass through each other |

**Why it's rare, from the code** (`beam_space.gd` `_clashCheck` and `fire`, `stick.gd`, `interrupts.json`):

1. **The incoming beam stops your answer.** "A heavy, a beam or a grab stops" a hold. If you start charging when you see the rival's charge, their front breaks your charge as it reaches you. So the only answer that survives starts after their front has hit you.
2. **By then, their beam may be dark.** A beam stays lit for its front's flight plus its hold: 0.33 s at stage 1, 0.6 at stage 2, 0.9 at stage 3.
   - **In open air** its front flies its full reach (56 to 88 bh at stages 1 to 3).
   - **When the ground stops it at you,** as when it's fired down at a grounded fighter, it's lit only for its flight to you plus its hold.

   | Their beam | Lit, open air | Lit, stopped at you (10 / 30 / 50 bh) | Its front reaches you (10 / 30 / 50 bh) |
   | :--- | ---: | ---: | ---: |
   | Stage 1 | 62 ticks | 28 / 43 / 58 | 8 / 23 / 38 |
   | Stage 2 | 75 | 41 / 52 / 63 | 5 / 16 / 27 |
   | Stage 3 | 91 | 58 / 67 / 75 | 4 / 13 / 21 |

   - **When your answer can fire:** at the soonest, 18 ticks (12 to stage 1, plus the 6-tick fire) after you can start it. You can start it only after their front has touched you and its hit-stop has passed (point 1), and after you've seen it coming (about 15 to 20 ticks from their fire).
   - **So a stage-1 beam stopped at you can't be answered at any range,** and one from 50 bh can't even in open air. Elsewhere the margin is about 5 to 26 ticks, and all of it depends on waiting for their front to hit you first.
3. **Both beams fully out never clash** ("no front is travelling"). An answer that fires as the other beam's front finishes, with both landed, is lost.
4. **Any exchange other than a brawl blocks it** ("something else plays: the beams go on").
5. **The computer answers only 30 to 40% of the time,** so most clashes need the player to answer, and the player meets 1 and 2 above.

**B0, measured** (Encounter, `docs/director/b0-clash-misses.md`, Orb's state), corrects that list:
- **1 never happens inside the window.** The "lit meets" rule already keeps a hold started under fire. What fails is the meeting, not the hold.
- **2 isn't what closes the window, and the ground changes nothing.** The beam is a stream of pieces flying from the shooter's hands. An answer meets only the front, or a piece still between the fighters. Once the stream's tail has gone past you, your answer has nothing to meet, though their beam is still out. B0 calls this **passed**.
- **3 is never seen. 4 is 1% of misses, always a light.** A 2% one-tick edge is the "geometry" that 12.2 answers.
- **The latest push that meets,** in ticks after their fire: stage 1, 5 / 13 / 21 at 10 / 20 / 30 bh; stage 2, 28 to 56; stage 3, 45 to 67. A push during their charge always meets. So a player reacting in 15 to 20 ticks can't answer stage 1 inside 20 bh, and can answer stages 2 and 3 at every range.
- **The front's hit-stop is 9 ticks** at every stage and range, and the stream stands still in it.
- **5 is most of it in computer duels.** At Medium only 19% of beams met. Its draw said no (31%) or step out (31%). 5% were fire-backs it drew and couldn't start (the code refuses one while its own stick hold is on, and when it's stunned, busy or short of ki). 10% were answers started and never fired: 20 of those 28 were its own beam, already charging and held past the rival's. That's 1.7 clashes a match, against the band's 2.5 to 6.

## 12. What should change

**First: two beams fired at each other within a fair window meet and clash.**

1. **You can answer under fire: already true** (B0). A hold started while their beam is coming or on you isn't stopped by it. Nothing to build; it stays a QA row. You still take its front's 40% and every tick you're inside it. A heavy blow or a grab still stops the hold.
2. **An answer meets head-on.** A fire-back inside the assist cone of an incoming beam fires exactly along that beam's line, so the 15° and overlap tests always pass. A beam aimed elsewhere passes, as now. There's no glance and no deflect. This also closes B0's 2% one-tick edge.
3. **An answered stream waits at your hands.** This replaces the 0.75 s floor, which B0 showed was set on the wrong clock.
   - **The catch.** From the tick your answer's hold starts (RB, the stick back along their line within its 15° assist), their stream stops at you as it stops at the ground, with the same impact look, instead of flying past. Its end stays there, lit, until your answer fires into it.
   - **Where it starts.** The struggle starts there, at your hands. Today's `startAt` middle still slides it to the middle over the count-in. Whether a late catch should start nearer you is B1's call.
   - **How long it waits.** At most **20 live ticks** (`catchTicks`, data) from when their tail reaches you; a stage-1 answer pushed on that tick fires in 19. Hold for a bigger stage than that and their beam is gone: greed can cost the clash.
   - **Letting go.** Let go, or have your hold stopped, and the caught pieces fly on; the beam ends as today.
   - **Damage.** You take what you took: every tick inside, capped by the beam's whole (the room rule), so a caught beam never deals more than one that passed. A caught stream carves nothing past you.
   - **Unanswered beams don't change.** No longer pour, no damage spread, no N2 re-read.
   - **So you can push until their tail reaches you,** about 20 to 30 ticks later than B0's table in every cell. The shortest, stage 1 at 10 bh, goes from 5 to about 34 ticks (0.57 s) after their fire. A 15-to-20-tick reaction clears it with about 14 to spare. Counted from their charge's glow, it's at least 54 ticks (0.9 s).
   - **Fallback, if the look gate rejects the catch:** a stage-1 pour floor (`lastsSec[0]`, 0.33 s to about 0.55 s). It lengthens every stage-1 beam, so it's second choice.
4. **A clash outranks an exchange.** Any exchange but a finisher or a cinematic gives way to a clash, as a brawl does today. Two landed beams that meet while one is still lit clash. B0 puts this at 1% of misses (always a light); it's cheap, so it stays.
5. **The computer answers, and its own beam counts.** All four parts sit in B2:
   - **a. A beam it's already charging is its answer.** With a beam coming at it, a computer already holding its own beam turns it onto the incoming line (point 2) and fires at the stage it has, the moment it may: stage 1 at the least, inside the catch's 20 ticks. A hold it starts after the rival's fire counts the same. Every level; Easy after its 18 reaction ticks.
   - **b. A fire-back it draws while its own hold is on is that hold,** not a refusal. The other refusals stay: stunned, busy, or short of ki.
   - **c. A fire-back fires at stage 1,** never held past it.
   - **d. Then the rate.** `aiFireBack` goes up 0.05 a level at a time, read after each step against the band (§14). The step out keeps its share of the rest: it's the escape, and the same chance sidesteps seekers.
   - **The estimate.** B0's Medium misses that a to c reach (28 never fired, 14 couldn't start) come to about 1 clash a match; most should turn into clashes, so 1.7 goes to about 2.4. Each 0.05 step adds about 0.3, so one or two steps reach the band.

**Then: the clash itself, direct and dramatic.**

6. **The push you can see.**
   - Each beam pushes the meeting point along the one line with its stage's force (§2's beam force) and its power level. The point moves by the difference.
   - Holding drains ki at the stage's rate. Empty, your push falls to a floor and your beam visibly thins.
   - **A press on the beat is the surge:** the skill stays.
   - Who is winning, and by how much, reads from the point's speed and its side.
   - **What's pressed:** hold RB and the stick toward the rival, press on the beat, let go to end it.
7. **It bursts where it stands.**
   - The meeting point tears the ground under it (World's carve) and throws bodies near it outward by §2's law.
   - When the clash ends (an overwhelm, a let-go or empty ki), it bursts where it stands, sized by what both beams fed it. A clash lost close to you costs more, and one won close to them pays more.
   - An even end still detonates in the middle.
   - This replaces "half the other beam".
8. **Breaking a clash for your partner.** A blow or blast that lands on a fighter holding a clash drops their push to the floor for its stun, and the point runs their way.
9. **Two beams on one meeting point** (B5) wait on Orb's Unison pick and Legal's near-fusion row (RL-249 (5)). Orb's "YES cross the beams" was about two beams on one enemy (§5), not a clash of three.
10. **Pile-On is unchanged** until an enemy has a beam. An elite with one clashes by the same law.
11. **Slow motion, maybe, only here, and later.** Orb would consider it for beam struggles, "very tastefully done", and only after the game-speed pass (Part D). It isn't in these pieces.

## 13. Clash pieces (re-costed without the deflect)

| # | Piece | Owners | Size | Waits on |
| ---: | :--- | :--- | ---: | :--- |
| B0 | **Why answers miss,** measured by cause (§11) | Encounter (probe), QA | 0.5M | **Done** (8aee3bb41) |
| B2 | **Clashes that happen** (§12, 2 to 5): head-on, the catch, outranking an exchange, the computer's own beam and rate | Encounter. The catch's stream rule sits in Simulation's `sim/core/beam_seg.gd` (a grant, or Simulation's hand) | About 0.5M (Encounter's 0.3M plus the catch), and about 105 minutes of runs | B0 |
| B1 | The push you can see, the drain, the beat as surge (§12, 6) | Encounter 2M, Combat 0.5M | 2.5M | Orb's answer (taken as yes by the EP) |
| B3 | It bursts where it stands: the carve, the throw, the sized burst (§12, 7) | Encounter 1M, World 0.5M, VFX and Audio 1M | 2.5M | B1, and C1 for the throw |
| B6 | The read: the point's speed and side, and the beat panel kept for the first three | UI, VFX | 0.5M | B1 |
| B4 | Breaking a clash for your partner | Encounter | 0.5M | B1, and 2v2's cross rule |
| B5 | Two beams on one meeting point | Encounter, Simulation | 1.5M | B1, Orb's Unison pick, Legal |

**Order: B0, B2, B1, B3 with B6, B4, B5.** About 8.5M in all, B0 spent. Combat's 0.5M went with the floor. **B2 works with today's struggle too,** so Orb feels clashes happen before the push changes.

## 14. Clash QA rows

- **An answer started within 20 ticks of the rival's fire, stick back along the beam,** meets and clashes at least 95 in 100, at stages 1 to 3, from 10 to 60 bh.
- **Answers that didn't meet,** by B0's causes (passed included), reported before and after B2 on B0's probe. Every cell of the latest-push grid moves about 20 to 30 ticks later; stage 1 at 10 bh reaches 30 or more.
- **The catch.** A caught end waits no longer than `catchTicks`. A let-go releases it, and the beam ends as today. No beam, caught or not, deals more than its whole.
- **Unanswered beams play as before B2:** the same pour, reach, damage and carve. Buildings fallen a match, read (a caught stream carves nothing past the answerer).
- **The computer.** Answers started and never fired: at most 2% of beams (B0: 10%). Fire-backs refused because its own hold was on: 0.
- **Clashes a match,** for the kit player on Easy and Medium: in the 2.5 to 6 band (kept). If it's under, the lever is `aiFireBack`.
- Clashes started more than 15° off head-on, 0. Answers broken by the beam they answered, 0.
- **N2 kept:** damage per beam fired is at least the baseline's.
- **M4 kept:** against Easy, holding alone wins at least 70 in 100. Holding with the beat beats holding alone against Medium.
- Bursts sized by what the point held, reported. Bodies thrown, reported.
- A partner's blow on a clashing fighter: the point runs their way within the stun, every time.
- Orb's own read: do clashes happen when you want one, and can you tell who's winning, and why, from the picture alone?

## 15. For Orb, through the EP

1. **Nothing more on the clash now.** Orb's answer settles straight and head-on. The stand-in's toy can still show the push against today's steps if the EP wants Orb to feel it before B1.
2. **Later, with B5:** "Should two partners' beams add together in a clash, pushing the meeting point along their combined line?" That's the Unison pick.

# C. Ranged tuning

## 16. Today

These are trials in Orb's build (`ballistic-shots.md`, `beam-physics.md`):
- seekers turn 3° a tick (the charged shot 2°) and steer for 0.7 of the lead;
- lobs fly real arcs, and ground and buildings stop shots;
- beams fly at 6,000 plus 2,400 a stage, reach 72 to 136 bh, and have the 15° assist.

**Orb has played Pile-On with beams off lately, so the first tuning is Orb playing with them on.** That's the EP's call for the copy.

## 17. What to tune, and its pieces

- **Shots are bodies (C1).** A blast shoves what it hits by its momentum, so it moves a flying body more than a braced one.
  - **Shots that meet shots:** the lighter is spent and the heavier goes on, slowed by what it lost. A bolt can't stop a charged shot. Two equal shots burst together.
  - Simulation, 1M, after C1.
- **Seekers steer for known paths (C6).** A seeker after a flying body steers for the point on its known path, not 0.7 of a straight-line lead. A free body keeps 0.7, so the timed-sidestep rows don't move.
- **Shots may curve more** (Orb, 21 December, on shots that curve after firing: "actually this is cool").
  - The lever is a seeker's turn rate: the bolt from 3° a tick toward the directive's 4°, and the charged shot from 2° toward 3°, one step at a time.
  - The one pass stays, so a dodged shot never comes back and a timed sidestep still beats it. The sidestep window row is re-read at each step.
  - **Beams stay straight.** Nobody asked for a bending beam.
- **Ranged mustn't take over the rally.** Read the share of catches made by shots. If shots carry most of them, the lever is the bolt's momentum, down 0.1 at a time.
- **Beam reliability** (N2: damage per beam at least the baseline's, no-damage beams at most 15% on Easy and 25% on Medium) is re-read with the lead. Beams at flying bodies get their own row (§10).
- **Never** the assist past 15°, a tap window, or a homing beam.
- **Reads:** QA and Combat, 1M, after C1 and C6.

# D. Game speed (its own item)

## 18. Tune the speed before anything slows

**Orb, 21 December:** "the game could still use some tuning on the speed, still very fast paced, I would want to tune the current game speed to be perfect before considering slow motion".

- **What it is:** one pass over how fast the game moves, owned by **Combat with Game Design.** It covers flight flat out (3,500) and its ramp, the lunge, launch and send speeds, the hang's gravity, hit-stop, and how often blows land.
- **What it gives Orb:** a copy with today's speed and the proposal behind a switch, so Orb can play both and pick.
- **Why it comes first:** the co-op numbers come from flight speed and the hang: the reach table (§4), the pass's distance and time (§3), and the rush. They're re-read after it, and C4's pushes are set after it.
- **No slow motion** until it's done. Even then, only in a beam struggle, if Orb asks (§12, 7).
- **Size:** about 2M (Combat 1.5M, Game Design 0.5M). It waits on nothing but Orb's time to play it.
