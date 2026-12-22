# Co-op set-ups and pay-offs, the beam clash, ranged tuning, game speed

Owner: Game Design. 21 December 2026, seventh cut. Paper only. Rewritten after a hostile read of the sixth cut: rules that fought each other are gone, and the new numbers say how sure they are. Section and piece numbers are unchanged. Earlier cuts and their reasons are in git.

**Orb (21 December, `docs/ep/reviews/orb-lan-playtest-2026-12-20.md`):** "one player should be able to knock an opponent into the air, then the co-op partner could opt to rush attack and ping pong the enemy back, or spike them into the ground, or alternately charge up a beam attack and fire it at the airborne enemy. lets look for opportunities for emergent co-operative attacks that can be set up from either player's ring, given an appropriate distance and a fair timing window." Orb's later answers are in `docs/ep/reviews/orb-coop-feel-answers-2026-12-21.md`.

**How sure a number is:** *measured* (read from the game), *arithmetic* (worked out from the game's data, not played), or *first value* (a guess to tune).

## The short version

- **Setting up already works. What's missing is the partner's answer.** An up strike or a B launch already keeps an enemy in the air for 0.7 to 2.6 s (*arithmetic*). But the partner has three quarters of a second and 18 body heights (bh) to reach it, and a beam passes straight through it.
- **So four things are new:** you can hit a flying enemy until it lands, a press flies you to it from far away, beams and shots move it, and the grab tackles it out of the air.
- **One rule moves every flying body** (§2). No team move, no menu, no new button.
- **A rally speeds up because both players rush into it.** Changing hands is what keeps it alive.
- **Your partner's action never takes over your own screen,** and nothing is drawn on or over a fighter.
- **Beam clashes:** B2 is built and parked. Computer matches went from 1.68 to 2.67 clashes at Medium (*measured*).

# A. Co-op

## 1. What exists (790c2477d, Orb's state)

- **Either seat can hit, juggle and slam a broken body** for 45 ticks after each send, up to 6 hits or 2.5 s. Each hit in a row sends it 0.85 as far.
- **A press reaches about 18 bh** at tier 1 (the lunge: 4,000 a second for 20 ticks), and more once flight is faster than that.
- **Plain sends are short:** 1 to 3 bh. **A B break is a real launch,** at 707 to 1,817 a second at tier 1 depending on charge and power (*arithmetic*).
- **Beams pass through a body that's already broken.** No enemy in Pile-On has a beam.

## 2. One flying-body rule

A **sent body** is a broken pack body or a launched fighter. Each touch changes its velocity:

| Touch | What happens |
| :--- | :--- |
| **A blow** | It leaves along the blow's line at **the blow's own send, plus 0.6 of any speed it had toward the hitter.** At the end of a rush (§4) the blow's own send is multiplied by the rush's speed: 3.2 times at tier 1's flat out (*first value*, Combat's) |
| **A spike** (B or the down strike on a juggled body) | Down at 2,000, as today, plus the speed it was already falling at |
| **A shot or a beam** | Its push is **added** along its line. A bolt pushes like a light, a charged shot like a medium, a beam like its break today. One push a beam |
| **A planned smash in flight** (rulings 12-21 §2) | A partner's blow adds its send along **the smash's own line.** It never turns or replaces it |
| **A building or the ground** | `SimMeet` and the ground window, as today. A building gives back 0.6, the same as a fist |
| **The cap,** after any touch | The larger of 2,500 and the toucher's own full launch at their tier and power (`power.json`), so no launch the game already makes is cut |

**What that means in play:**
- **A lunge is a plain hit.** Its 4,000 a second never counts. Counted at even a quarter, it would send a light about 29 bh, and 12-20 §3 already threw out 17. Only the rush multiplies.
- **The weight still matters.** Multiplying keeps a heavy well above a light. The old added share made them nearly equal (1,270 and 1,103).
- **A light from behind takes the pace off a fast body.** That's how you bring a hard pass under control.
- **Returns climb** (*arithmetic*, from a 707 pass, both players rushing flat out):

  | Returned with | 1st | 2nd | 3rd |
  | :--- | ---: | ---: | ---: |
  | Heavies | 1,688 | 2,277 | 2,500 (cap) |
  | Mediums | 1,387 | 1,796 | 2,041 |
  | Lights | 1,154 | 1,422 | 1,583 |

  Heavies from a standing hit level off just under 1,000.

**Alone, this changes:**
- a flying body can be hit until it lands;
- one coming back at you off a wall goes back harder;
- you can rush after your own launch;
- your beam moves it, and your spike adds its fall.

Every other solo send is today's.

**Pay-offs nobody wrote,** and the test that the rule works: bolts keep a body up from range; a tower returns a pass; a body one player hits flies into the other's beam; two beams push one enemy together (Orb: "YES cross the beams"); knock an attacker off your partner and they catch it.

**Simulation's questions** (`docs/architecture/flying-body.md`), answered:
1. **A shot's direction:** yes, the table's rise turned to the shot's heading.
2. **The spike:** add the body's fall whole, and nothing for the striker's dive. A dive would reach the tier 1 cap by itself, so passing high would stop mattering.
3. **A planned smash:** its own speed is kept and the send is added along **its** line. "Along the blow's line" would turn it.
4. **Its own switch:** yes.
5. **Heft:** 1 for every kind. It stays in the formula and out of the first build.
6. **Two changes to the note:** `a·max(0, w·n)` becomes a multiplier on the send, `1 + 2.2 × (rush speed along n ÷ 3,500)`, and exactly 1 for a lunge or a standing hit. And `v` is read with the launch's travel factor divided out, as `SimMeet` reads it. Otherwise a B pass comes back 1.5 times too fast.

## 3. The pass

**A near pass exists today, and a far one nearly does:**
- **Close by, the up strike.** It hangs a body 0.7 to 1.3 s by weight (*arithmetic*). Combat is confirming it.
- **Further, B with the stick up and toward your partner.** The planner has an uppercut and a flat smash but nothing between. It gains one choice, **an arc that comes down in your partner's reach.** Speeds stay as they are.

| The B pass at tier 1, meter empty to full | Flies | In the air |
| :--- | ---: | ---: |
| Tap | 6 to 10 bh | 1.0 to 1.3 s |
| Charge level 2 | 12 to 18 bh | 1.5 to 1.9 s |
| Charge level 3 | 19 to 28 bh | 2.0 to 2.6 s |

(*Arithmetic*, at 45° over level ground.)

- **Bruisers are the ones worth passing.** They take 12 light hits to break against a fodder's 6, so a player finds it out by hitting one. `pile-on-waves.md` gives them room.
- **Nobody has measured how far apart two players are when one breaks an enemy.** QA reads that first. It decides whether the tap is enough.

## 4. The window and the rush

- **A flying body can be hit until it lands,** by either player. The 45 ticks go.
- **A change of hands starts the juggle fresh:** the 2.5 s and the 0.85 begin again. Six hits in all still end it. Without this, a hard return flies longer than the juggle is allowed to last.
- **A planned smash can't be juggled until it arrives.** Your partner can drive it on (§2).
- **Point at a flying body and press.** Point as today: the left stick within 45°, or a right-stick strike toward it.
  - In lunge reach, it's today's lunge.
  - Beyond it, **the rush:** you fly flat out to where the body will be. After a third of a second to see it and press, that's about 28 bh for a tap's pass and 75 for a level 3 (*arithmetic*).
  - A press you didn't point never goes to a flying body out of reach (Orb: no surprise targets).
- **The rush follows the body's real path,** walls included. If you can't reach it any more, the rush stops there, with no penalty. If it lands first, you arrive for the ground hits.
- **A rush that set off in time counts,** even if the juggle's clock runs out on the way. It never blocks your partner's hit.
- **Rings:** on one shared ring all of this works. On two, shots and beams cross already, and the rush waits for C10.

The juggle's 1 bh ceiling stays: above it a send goes level, which is what a return wants. A pass is a launch, so the ceiling never touched it.

## 5. Orb's four pay-offs

| Pay-off | You press | What happens |
| :--- | :--- | :--- |
| **Send it back** | Any attack, pointed at it | You rush in and hit it back, faster than it came |
| **Spike it** | B or the down strike | It goes into the ground. One already falling goes deeper: it breaks through a low tower's roof, where a level one sticks in it (*arithmetic*). The crater follows its speed, up to the slammer's tier |
| **Beam it** | RB and the right stick | It's thrown along the beam into whatever is behind it, and your partner can meet it there |
| **Tackle it** (Orb: "a fighter collides in a spear-tackle with an enemy launched in an arc just sounds exhilerating") | Held A, pointed at it | You fly to it and carry it on at half your speed, it in front, until your stick, 90 ticks or a wall ends it |

**The beam's aim leads.** The 15° assist centres on where the body will be when the beam gets there, then the beam flies straight. If someone moves the body after you fire, you miss. Without the lead, a stage-1 beam at 30 bh arrives when a juggled body has moved about the beam's own width, and a pass has moved further.

**The tackle's rules:**
- Down on the stick is a spike, and across or up is a send. At a building the enemy meets it by `SimMeet` and you stop at the face. At the ground both of you land in the crater.
- It counts as one of the six hits, and shares the grab's 90-tick lockout.
- A fighter who's tackled keeps the grab's ways out (`grapple.md` §3 and §4). Legal's g03 holds: in view every tick, at most 3 bh a tick.
- In Pile-On, Controls checks what A does there today first.

**Showboating** (Orb: "more flashy rallies"): a rally's trail and hits grow with its speed, and four returns is a moment for the partner inset and a voice line.

**The pay:** when one player breaks an enemy and the other finishes it, **both get the finisher's energy.** That's 2 for fodder and 4 for the rest, plus 2 for a slam.

## 6. Later: a real fighter as the victim (2v2)

- From the top of a launch, the launched fighter can guard (half the hurt, half the push) or burst (30 ki, breaks the launch and shoves everyone near).
- One partner pay-off per launch.
- A 1v1 doesn't change. The rest is written when C9 starts.

## 7. Knowing a pass is coming

**One test for every tell:** your partner sent the body, and your rush can still meet it. It fires once per change of hands. Nothing tells you about a body you can't reach.

| Who | The piece |
| :--- | :--- |
| **Audio** | A whoosh from the body's side, louder as it comes. The rally's hits climb |
| **Controls** | One pad tick, quieter while you're mid-blow, clearly unlike the target tap |
| **UI** | The partner pointer at the screen's edge pulses. **The first three times, the attack button's picture shows beside it,** then never again. A "Co-op hints" switch turns it off or back on. It appears and goes in one tick |
| **Camera** | **On your own screen,** your picture moves only for your own press. On a shared screen, the shared picture already frames both of you. The partner inset gains the pay-off as a moment |
| **Narrative** | A call on the pass and one on the catch, under the bark limits, by the Voice Lines Director |
| **Accessibility** | Each tell works by sound alone or by rumble alone, and the pulse passes Reduce flashing |

## 8. Online

- Everything runs in the sim from both players' inputs. No new input bits.
- Tells, voice lines and the inset wait for confirmed ticks. Your own hit doesn't.
- **The shortest window is a light's arc, 40 ticks.** Four times Netcode's delay is 8 ticks on LAN and 24 online up to about 120 ms, so it fits. At 400 ms short arcs don't fit, and passes do.
- `rollback_check` gains a rally with a late input.

## 9. Pieces

About 1M tokens is one session with its gates. Sizes are guesses until the owner quotes.

| # | Piece | Owner | Size | Waits on |
| ---: | :--- | :--- | ---: | :--- |
| C2a | A beam moves a flying body: one push along its line (shots already do) | Encounter | 1M | Nothing |
| C6 | The beam's lead, and seekers on known paths (§17) | Simulation 1M, Encounter 0.5M | 1.5M | Nothing |
| C8 | Both get paid, the feed line, QA's counters | Encounter, QA | 0.5M | Nothing |
| C3 | Hit until it lands; a change of hands starts fresh | Encounter | 0.5M | Nothing |
| C4 | The pass's arc in the planner | Encounter | 0.5M | Nothing |
| C1 | The flying-body rule (`flying-body.md`), and the drive on a smash | Simulation 2.5M, Combat 0.5M | 3M | Combat's numbers |
| C5 | The rush | Encounter 1.5M, Simulation 0.5M | 2M | C1, C3, game speed (Part D) |
| C7 | The tells (§7) and the showboating | Audio, Controls, UI, Camera, Voice Lines, VFX | 3M | C5 |
| C11 | The spear tackle | Encounter 1M, Simulation 1M, Combat 0.5M, Animation 0.5M | 3M | C1, C5 |
| C9 | 2v2 | Simulation 2.5M, Encounter 1.5M, Combat 0.5M, QA 1M | 5.5M | The cross-fight resolver |
| C10 | The rush across two rings | Simulation | 1.5M | The rings' first cut |

**Order,** after Orb's notes from the LAN copy:
1. **The beam:** C2a, C6 and C8, about 3M. It's the pay-off Orb named that doesn't exist at all.
2. **The cheap half of the pass:** C3 and C4, about 1M. Orb and Orb 2 can feel whether passing is fun before the big pieces are paid for.
3. C1 and C5, then C7, then C11. Pile-On comes to about 15M in all.

**Cut in this read:** the beam's push every tick (C2b), heft by kind, the 8 bh ceiling, the press that chose a pass for you, and the setter's separate bonus.

**Switches:** `coop.enabled` in `horde.json`, off on main with a trial row. The rule has its own, in `flying.json`.

## 10. QA, and rulings this changes

**Read before building:** how far apart two players are at each break; how many breaks a run are launches toward the partner.

**With the switch on** (Pile-On, two pads, Orb's state):

| Row | Target |
| :--- | :--- |
| Switch off: the match's hash | Unchanged |
| Lunge or standing hits on a body at rest that don't fly today's distance | 0 |
| Speeds over the cap; launches the cap cut | 0; 0 |
| Passes tried, and passes the partner hit | Reported |
| Rallies: how many, the longest, and the speed of each return | Reported |
| Rushes that missed a body nobody else touched | 0 |
| Presses that went to a far body the player didn't point at | 0 |
| Beams at flying bodies from 20 to 40 bh, stage 1, that touch | At least 70 in 100, with today's aim beside it |
| Tells for a body out of reach, on unconfirmed ticks, or more than one per change of hands | 0 |
| Your own screen moved by your partner's action | 0 |
| Solo runs, switch on against off: hits per juggle, wave length, body lost | Reported; the body lost stays in 20 to 45% at Medium |

**Rulings it changes:**
- 12-20 §2: the 45-tick window goes, and the 2.5 s and the 0.85 start again on a change of hands. The slam adds the body's fall.
- 12-20 §5: beams move broken bodies, and both players are paid.
- 12-21 §1: a slam's crater follows its speed, up to its tier.
- 12-21 §2: a partner's blow drives a smash.
- `grapple.md`: the tackle can meet a flying body.
- `two-v-two.md` and `control-rules.md`: with C9 only.

# B. The beam clash

**Orb, 21 December:** "beam struggles are pretty rare in the current version just because of the timing, while a deflect could be cool, I'd prefer to keep them straightforward and dramatic. satisfying, dramatic, direct beam confrontations should be what we're aiming to provide players with."

## 11. Why clashes were rare (measured)

Encounter's B0 (`docs/director/b0-clash-misses.md`) replaced my guesses:
- **The window was the stream.** A beam is a stream flying from the shooter's hands. Once its tail had passed you, your answer had nothing to meet. At stage 1 from 10 bh you had 5 ticks after the fire.
- **Your answer was never knocked out** by the beam it was answering.
- **The computer mostly didn't answer.** 19% of beams at Medium met another, and 10% of its answers were started and never fired.

## 12. What changes

**B2, clashes that happen: built and parked** (`docs/director/pending/b2-answers/`), waiting on Rendering's look gate.

1. **You can answer under fire.** Already true.
2. **An answer fires straight back along the incoming beam** when you aim within 15° of it. Aimed elsewhere, it passes.
3. **The catch.** While you charge an answer, the incoming stream stops at your hands and waits, at most 20 ticks after its tail arrives. Let go and it flies on. You never take more than the whole beam. A beam nobody answers is unchanged.
4. **A clash outranks other moves,** except a finisher, a grab or another beam exchange.
5. **The computer answers with the beam it's already charging,** and fires back at 0.4 (Easy and Medium) and 0.45 (Hard).

**Measured, before and after:**

| | Before | After |
| :--- | ---: | ---: |
| Clashes a match, Medium (40 matches) | 1.68 | 2.67 |
| Clashes a match, Easy (20 matches) | 1.8 | 2.85 |
| Latest answer that meets, stage 1 from 10 bh, open air | 5 ticks | 50 ticks |
| The same, when the beam is stopped by the ground | 5 ticks | 33 ticks |
| Answers started and never fired, Medium | 10% | 1.4% |

Hard wasn't read. These are computer against computer.

**Then the clash itself** (*nothing here is built or measured*):

6. **A push you can see.** Each beam pushes the meeting point by its stage and its fighter's power. Holding drains ki. **Empty doesn't end it:** your beam thins and your push drops to its lowest. A press on the beat is the surge.
7. **However it ends, it bursts where it stands,** sized by what both beams fed it. It ends when the point reaches a fighter, someone lets go, or both are empty. It tears the ground and throws whoever is near. So losing close to you hurts more. This replaces the time-out, the half beam and the separate even ending.
8. **Your partner can break a clash.** A blow or shot on a clashing fighter drops their push to its lowest while they're stunned.
9. **Two beams on one meeting point** wait on Orb and Legal (RL-249 (5)).
10. **Pile-On has no clash** until an enemy has a beam (`pile-on-waves.md`).
11. **Slow motion** only here, only if Orb asks, and only after Part D.

## 13. Clash pieces

| # | Piece | Owner | Size | Waits on |
| ---: | :--- | :--- | ---: | :--- |
| B0, B2 | Why, and clashes that happen | Encounter | Done | The look gate |
| B1 | The push, the drain, the surge | Encounter 2M, Combat 0.5M | 2.5M | Orb feeling B2 first |
| B3 | The burst | Encounter 1M, World 0.5M, VFX and Audio 1M | 2.5M | B1; C1 for the throw |
| B6 | Who's winning, from the point's speed and side | UI, VFX | 0.5M | B1 |
| B4 | Breaking a clash for your partner | Encounter | 0.5M | B1 |
| B5 | Two beams on one point | Encounter, Simulation | 1.5M | B1, Orb, Legal |

## 14. Clash QA

- **B2's rows stand as Encounter ran them** (144 of 144 answers within 20 ticks met). What's left: Hard, and a person playing, in the band of 2.5 to 6 clashes a match.
- **Beam damage (N2):** damage per beam fired is at least the baseline's.
- **B1:** holding alone beats Easy at least 70 in 100, and holding with the beat beats holding alone at Medium.
- **B3:** burst size against what the point held; bodies thrown. Reported.
- **Orb's read:** do clashes happen when you want one, and can you tell who's winning from the picture alone?

## 15. For Orb, through the EP

Nothing now. With B5: "Should two partners' beams add together in a clash?"

# C. Ranged tuning

## 16. Today

In Orb's build: seekers turn 3° a tick (charged shots 2°) and pass once. Lobs fly real arcs, and ground and buildings stop shots. Beams fly at 6,000 plus 2,400 a stage, with the 15° assist.

## 17. What to tune

- **Shots move what they hit** (C1). When shots meet, the heavier goes on and two equals burst. Simulation, 1M, after C1.
- **Seekers steer for a flying body's real path** (C6). Against a free fighter they keep today's 0.7 of the lead, so a timed dodge still works.
- **Shots may curve more** (Orb: "actually this is cool"). Bolts go from 3° toward 4° a tick and charged shots from 2° toward 3°, a step at a time. The dodge window is re-read at each step. Beams stay straight.
- **Shots mustn't take over the rally.** If most catches are shots, a bolt pushes less.
- **Never** an assist past 15°, a tap window or a homing beam.
- **Reads:** QA and Combat, 1M, after C1 and C6. Damage per beam (N2) is re-read with the lead.

# D. Game speed

## 18. Tune the speed before anything slows

**Orb, 21 December:** "the game could still use some tuning on the speed, still very fast paced, I would want to tune the current game speed to be perfect before considering slow motion".

- **One pass over how fast the game moves,** by Combat with Game Design: flight and its ramp, the lunge, launches and sends, the hang, hit-stop, and how often blows land. Combat is measuring it now.
- **Orb gets one copy with both speeds behind a switch,** and picks.
- **It comes before the rush (C5),** because every *arithmetic* number in Part A is made from flight speed, launch speed and the hang. They're all worked out again afterwards.
- **Size:** about 2M (Combat 1.5M, Game Design 0.5M).
