# Co-op set-ups and pay-offs, the beam clash, ranged tuning, game speed

Owner: Game Design. 21 December 2026, fifteenth cut. Paper only, but Research's toy has run this rule thousands of times by script and it climbs (`prototype/rally-toy/FINDINGS.md`, last heading, and `lab-9.txt`), and Combat has measured the pass (`docs/combat/co-op-pass-and-rally.md`). The eleventh cut changed when a body you've sent to your partner is yours to hit again (§2). The twelfth answered Camera (`docs/camera/co-op-passes.md`): what happens to a return nobody meets (§4), and why the cap stays while the tell comes sooner (§7, C7a). The thirteenth follows Research's check of the eleventh: "no room for a return" is 2 bh, not 5 (§4), two figures of mine are corrected, and §2 says what you may still do to your own pass. The fourteenth follows Research's charged return: a strike pointed at your partner never hits your own pass, and the page no longer calls the charge a timed press (§2). The fifteenth says what charge levels 2 and 3 send (§2, Combat's numbers) and gives QA's blind pair two rhythms (§10). Section and piece numbers are unchanged. Earlier cuts and their reasons are in git.

**Orb (21 December, `docs/ep/reviews/orb-lan-playtest-2026-12-20.md`):** "one player should be able to knock an opponent into the air, then the co-op partner could opt to rush attack and ping pong the enemy back, or spike them into the ground, or alternately charge up a beam attack and fire it at the airborne enemy. lets look for opportunities for emergent co-operative attacks that can be set up from either player's ring, given an appropriate distance and a fair timing window." Orb's later answers are in `docs/ep/reviews/orb-coop-feel-answers-2026-12-21.md`.

**How sure a number is:** *measured* (read from the game), *toy* (Research's script, no hands), *arithmetic* (worked out from the game's data, not played), or *first value* (a guess to tune).

## The short version

- **Setting up already works. What's missing is the partner's answer.** A medium up strike keeps an enemy in the air for about a second (*measured*), and a B launch for up to 2.6 s (*arithmetic*). But the partner has three quarters of a second and 18 body heights (bh) to reach it, and a beam passes straight through it.
- **So four things are new:** you can hit a flying enemy until it lands, a press flies you to it from far away, beams and shots move it, and the grab tackles it out of the air.
- **One rule moves every flying body** (§2). No team move, no menu, no new button.
- **A rally speeds up because it changes hands.** Hit an enemy your partner sent and it goes back at them more than three times as hard, from any distance, standing or flying. Hitting your own is a plain hit. In the toy every return climbs, and the sixth hit ends it.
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
| **A blow** | It leaves along the blow's line, or at your partner (§4), at **the blow's own send, plus 0.6 of any speed it had against the way you send it.** On a body **your partner sent,** the blow's own send counts **3.2 times** (*first value*), at every tier and from any distance |
| **A spike** (B or the down strike on a juggled body) | Down at 2,000, as today, plus the speed it was already falling at. On a body your partner sent it counts 3.2 times like any blow, so it goes down at the cap |
| **An up strike** | Today's exactly: no 3.2, and none of the body's speed kept. It's how you catch a hard return and set it up again: a medium one buys about a second |
| **A throw out of a tackle** (§5) | Across: a heavy's send **plus the carry's own speed** along the line you throw, or 0.6 of it if you throw back the way you came. Down: a spike, plus any speed the carry had downward. Up: today's throw up, 4 bh. Never the 3.2, because you're already holding it |
| **A shot** | Its push is **added** along its line. A bolt pushes like a light, a charged shot like a medium |
| **A beam** | **It takes the body with it:** whatever speed the body had along the beam, plus the beam's push, and its sideways speed is gone. The push is a launch at the beam's share of your full launch (`power.json` `beam.levels`): 1,000, 1,414 and 2,000 for stages 1 to 3 at tier 1 (*first value*). One push a beam. **Two beams on it at once** send it between them, with both pushes |
| **A planned smash in flight** (rulings 12-21 §2) | A partner's blow adds its send along **the smash's own line.** It never turns or replaces it |
| **A building or the ground** | `SimMeet` and the ground window, as today. A building gives back 0.6, the same as a fist |
| **The cap,** after any touch | The larger of 2,500 and the toucher's own full launch at their tier and power (`power.json`), so no launch the game already makes is cut. It flattens a rally; it doesn't end one |

**"Your partner sent it"** means theirs was the last blow, charged shot, beam or throw to move it. A bolt nudges a body but never changes hands, so bolts can't buy the bonus. A wall doesn't change hands either. The bonus, the juggle's fresh start (§4) and the tells (§7) all use this one test.

**Why it isn't the rush any more.** The seventh and eighth cuts paid the 3.2 only at the end of a rush, and a rush only starts beyond about 18 bh. The first rush leaves the partners 6 to 13 bh apart, so the next return was a plain hit: 1,688, 1,408, 1,240 (*arithmetic*, Combat). In Research's tables for the seventh cut, 3 rallies in 100 built at 24 bh apart and none at 30 (*toy*).

**What that means in play:**
- **Alone, nothing changes hands,** so no lunge or rush of your own is ever multiplied.
- **You can stand and return it.** The body comes to you, and the rally stays in one picture.
- **The weight still matters:** a light, a medium and a heavy stay well apart.
- **No duds.** The toy gave a body chased from behind none of its speed, because this page said "toward the hitter". It's the send's own line that counts: turn a body round after it has flown past you, and it keeps the 0.6. A medium off a 2,500 body then leaves at about 2,460, where the toy's came out at 300 to 400 (*arithmetic*).
- **Returns climb** (*arithmetic*, from a 707 pass):

  | Returned with | 1st | 2nd | 3rd |
  | :--- | ---: | ---: | ---: |
  | Heavies | 1,688 | 2,277 | 2,500 (cap) |
  | Mediums | 1,387 | 1,796 | 2,041 |
  | Lights | 1,154 | 1,422 | 1,583 |

  In the toy, mediums from any B pass go 1,316, 1,780, 2,013 and 2,187, the same from 12 to 48 bh apart. **The everyday rally is mediums and lights,** and they climb to the sixth hit without sitting at the cap.
- **A heavy return is a charged right-stick strike,** pointed anywhere but down. B spikes, and so does the down strike. Today any charged strike slams a body in the air, whichever way you point it (`horde.gd` `_slams`, weight 3). That's wider than 12-20 §2, which gave the slam to B and the down strike only. **So the direction decides:** down slams, and anything else sends, as a heavy. Alone too. No new button.
- **3.2 stays.** From 2.5 to 4 it climbs well; at 2 it tops out near 1,460, and at 5 it's at the cap by the second return (*toy*).
- **The sixth hit ends it.** Hits come 37 to 47 ticks apart, and even hands that need 36 ticks keep it climbing at 24 bh. Only slow hands standing close lose it early (at 8 bh, after two returns) (*toy*).

**Mashing works, and that's welcome.** Two mashers climb about as well as two who time their mediums: 1,467 to 2,197 by the fourth return at 24 bh, against 1,206 to 2,153 (*toy*). Orb's line is "Mashing: fine for beginners; experts should beat it" (vision.md, Questionnaire 8).

**Charge levels on a body in the air** (Combat's numbers, 21 December):
- **Your own body, or the pass you start:** levels 1, 2 and 3 send at 1, 1.5 and 2 times a heavy, about 395, 593 and 790 at tier 1. All three are under what breaks a house.
- **A body your partner sent:** a heavy's send at every level. With the 3.2 on top, level 3 would reach the 2,500 cap on the first return and nothing would climb. So level 1 is all a return needs, and holding longer earns nothing there.

**Experts beat it with the charged return.** Hold the right stick toward your partner for 12 ticks (level 1) as the body comes, and let go. That's a heavy.
- **It pays:** 1,667, 2,304 and 2,500 at 12 bh, the cap by the third return. Mashed mediums don't reach it in six (*toy*, Research, with the full hold).
- **It pays for planning, not timing.** The thirteenth cut called it a timed press, and that was wrong: letting go the moment it's full works as well as waiting for the body. What earns it is starting the hold while your partner still has the body.
- **It's a risk in a pack.** With a blow on each player every 2 s, 32 rallies in 100 end before the fourth return, against 10 for tapping (*toy*). So it takes a cleared space or a partner covering you. Let go early and you still send a medium.
- **Two people who hold and let go without looking reach the cap too, in the toy, if they do it fast** (hold 14 ticks, let go for 4). Slower (hold 13 of every 36), they stumble in 20 to 37 rallies in 100 at 8 to 16 bh, and 4 to 6 from further out. That stands until it's measured in the game. They're helping each other, and nobody loses by it. Energy won't stop them: level 1 costs 1 more than a quick strike. Blows and missed swings might.
- **If blind holding does as well in a real wave** (§10), the first thing to try is that a charged swing that meets nothing can't start another hold for 20 ticks (*first value*). It isn't in the rule now.
- **The hold stays 12 ticks.** Players who wait for it get their heavy 100 times in 100 (*toy*), so there's no need to shorten it.
- They also choose: a line through a building, the spike, the beam, the double-team smash (§4).
- **A tap earns nothing extra for timing.** I tried paying more for a blow that lands close to where you stood. Mashers earned it more often than players who time it. Paying for a single clean press would punish anyone who hits the pack between returns.

**One thing in it isn't welcome:** a masher spoils a good partner's rally by hitting their own pass again on its way out, at a plain 301. So:

**A body you've sent to your partner is theirs until they touch it or it lies still on the ground** (the end of the ground window, the tick it's down)**.** Your X, Y and B don't pick it, wherever you hold the left stick. **Only a right-stick strike does, and only one that isn't pointed at your partner.** Any other press goes to another enemy, or swings.
- **What counts as sent to them:** a pass (§3), a throw or strike aimed at them, and any X or Y on a body they sent, however close together you stand.
- **What doesn't:** your own juggle, an up strike, or a strike you pointed somewhere else. If your partner is down or has left, it's all yours.

- **A strike pointed at your partner never hits a body that's already theirs** (Research's line). Pointed means within 45° of the way to them. Your pass is flying at your partner, so every strike aimed at them was also aimed at it, and one player working the stick blindly spoiled 50 to 57 rallies in 100 at 8 to 16 bh. With this line it's 0 or 1, and 0 to 3 at the slower rhythm. You can still spike your own pass, or strike it up or away.
- **You can still shoot it, beam it or tackle it,** because each of those is aimed on purpose. A shot or a beam moves it and leaves it your partner's, so a beam can speed your own pass on its way. A tackle makes it yours for as long as you carry it, and a throw aimed at your partner makes it theirs again.

**It closes the gaps in the tenth cut,** which gave the body back when it hopped, when it had gone past your partner, when you hit it close to them, or when the left stick pointed at it. Stumbles in 100 rallies (*toy*, Research, 200 serves each):

| Body heights apart | 5 | 8 | 12 | 16 | 24 | 32 |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| One masher, stick at rest: tenth cut | 80 | 66 | 28 | 6 | 53 | 65 |
| **this rule** | 0 | 0 | 0 | 0 | 0 | 0 |
| One masher, stick held toward the body: tenth cut | 97 | 99 | 100 | 91 | 32 | 36 |
| this rule, no room within 5 bh | 2 | 2 | 0 | 4 | 8 | 9 |
| **this rule, no room within 2 bh** | 0 | 0 | 1 | 0 | 0 | 0 |
| Two mashers, stick held: this rule at 5 bh | 57 | 30 | 35 | 26 | 31 | 4 |
| **this rule at 2 bh** | 0 | 0 | 0 | 0 | 0 | 0 |

- **People who mash hold the stick toward the enemy,** so those are the rows that matter. The left stick no longer counts as pointing at your own pass.
- **24 bh isn't too far for a rally.** A tap's pass gives you a rush of about 28 (§4). One masher who flies after their own pass from 24 bh or more still ends 7 to 10 rallies in 100 before the fourth return.
- **The price:** if your partner ignores a pass, you don't get it back until it lies still. If they let one in four go by, 38 rallies in 100 end before the fourth return (*toy*). In a pack there's always another enemy to hit. If QA finds many passes nobody touches, the first thing to try is giving the body back at its first landing.
- **Corrected:** the eleventh cut said that none stumble with the stick held, and that 28 in 100 of two mashers' rallies end early. Both came from a fault in the lab's masher.

**Alone, this changes:**
- a flying body can be hit until it lands;
- one coming back at you off a wall goes back harder;
- you can rush after your own launch, for a plain hit;
- your beam moves it, and your spike adds its fall;
- a charged strike slams only when it's pointed down.

Every other solo send is today's.

**Pay-offs nobody wrote,** and the test that the rule works: bolts keep a body up from range; a tower returns a pass; a body one player hits flies into the other's beam; two beams push one enemy together (Orb: "YES cross the beams"); knock an attacker off your partner and they catch it. The first four came up by themselves in the toy.

**Four more the toy found, to protect:**
- **The ram:** a tackled pair sticks in a low tower alone, and goes clean through with your partner's beam in its back, from stage 1 up.
- **The far side:** a stage 2 beam puts a body **that's already flying that way** through a low tower, and your partner is waiting beyond. From rest, even stage 3 leaves it stuck.
- **The drop and lift:** spike it down at your partner, who knocks it back up. So your partner, and only your partner, can hit a spike before it lands. It goes about 10 bh up now, not 79, because the up strike is today's again. Camera needn't worry about it.
- **The steal:** your partner knocks it out of your tackle.

**A tower returns a slow pass, not a rally.** A low one gives back anything under 1,500 and is broken through from about 2,010. A tall one gives back up to about 2,460 (*arithmetic*). That's worth having: the harder the rally, the more it breaks.

**Simulation's questions** (`docs/architecture/flying-body.md`), answered:
1. **A shot's direction:** yes, the table's rise turned to the shot's heading.
2. **The spike:** add the body's fall whole, and nothing for the striker's dive. (The eighth cut counted the dive. With the bonus on changing hands, the striker's speed isn't in the rule at all.)
3. **A planned smash:** its own speed is kept and the send is added along **its** line. "Along the blow's line" would turn it.
4. **Its own switch:** yes.
5. **Heft:** 1 for every kind. It stays in the formula and out of the first build. The 3.2 multiplies the send after heft divides it, so if a bruiser is ever made heavy, a rally will feel it.
6. **The beam's row is new** (above): it isn't added like a shot, and it isn't a push every tick. Added, a body crossing at 1,500 slips out of the side.
7. **Two changes to the note:** `a·max(0, w·n)` goes, and so does `w`. A blow is `n × (m·s/h + k·max(0, −v·n))`, with `m` 3.2 on a body the partner sent and exactly 1 otherwise. The `k` term stays exactly as the note has it. An up strike is `m` 1 and `k` 0. A throw across out of a tackle is `n × (heavy's s/h + max(0, v·n) + k·max(0, −v·n))`, `v` the carry's velocity. And `v` is read with the launch's travel factor divided out, as `SimMeet` reads it. Otherwise a B pass comes back 1.5 times too fast.

## 3. The pass

**A near pass exists today, and a far one nearly does:**
- **Close by, Y with the stick up.** It keeps a standing enemy in the air for 58 ticks, about a second (*measured*, Combat). With the window open to the end (§4), a partner can press as late as 44, 39 or 33 ticks after it from 5, 10 or 15 bh away (*arithmetic*). A person needs about 20.
  - **X with the stick up isn't a pass.** It's 39 ticks and a third of a body height.
  - **Past about 15 bh the pass has to be B.**
- **Further, B with the stick up and toward your partner.** The planner has an uppercut and a flat smash but nothing between. It gains one choice, **an arc that comes down in your partner's reach.** Speeds stay as they are.

| The B pass at tier 1, meter empty to full | Flies | In the air |
| :--- | ---: | ---: |
| Tap | 6 to 10 bh | 1.0 to 1.3 s |
| Charge level 2 | 12 to 18 bh | 1.5 to 1.9 s |
| Charge level 3 | 19 to 28 bh | 2.0 to 2.6 s |

(*Arithmetic*, at 45° over level ground.)

- **Bruisers are the ones worth passing.** They take 12 light hits to break against a fodder's 6, so a player finds it out by hitting one. `pile-on-waves.md` gives them room.
- **Nobody has measured how far apart two players are when one breaks an enemy.** QA reads that first. It decides whether the tap is enough. A rally wants about 20 bh between the players; at 12, two in three die (*toy*).

## 4. The window and the rush

- **A flying body can be hit until it lands,** by either player, for the whole flight. The 45 ticks go. (Combat's measurement needs exactly this: a Y up strike flies for 58.)
- **A change of hands starts the juggle fresh:** the 2.5 s and the 0.85 begin again. Six hits in all still end it. Without this, a hard return flies longer than the juggle is allowed to last.
- **A planned smash can't be juggled until it arrives.** Your partner can drive it on (§2).
- **A return goes at your partner.** When your partner hit it last, X or Y sends it back at them, on the flatter line that comes down in their reach. If the blow is too weak to get there, it goes as far towards them as it can. If they're down, it's today's send.
  - **Within 2 bh of each other** there's no room for a return, so it goes along your blow's own line, still with the 3.2: a double-team smash. It still counts as sent to them (§2), so close up you take turns.
    - **It was 5, and that was wrong.** Two people flying at the same body are nearly always that close, and often past it, so the blow sent it on the way it was already going, at a flat 963 (Research). At 2 that all but stops.
    - **The smash is now something you choose.** From any distance, a right-stick strike pointed away from your partner sends it that way with the full 3.2.
  - **You can always choose otherwise:** a right-stick strike goes where you point it, and B spikes it. Point the strike within 45° of your partner and it's aimed at them too.
  - Aimed on the flat line a rally stays under about 8 bh, pass included (*toy*).
- **Point at a flying body and press.** Point as today: the left stick within 45°, or a right-stick strike toward it. For a body you've sent to your partner, only the right stick counts (§2).
  - In lunge reach, it's today's lunge.
  - Beyond it, **the rush:** you fly flat out to where the body will be. After a third of a second to see it and press, that's about 28 bh for a tap's pass and 75 for a level 3 (*arithmetic*).
  - A press you didn't point never goes to a flying body out of reach (Orb: no surprise targets).
- **The rush follows the body's real path,** walls included. If you can't reach it any more, the rush stops there, with no penalty. If it lands first, you arrive for the ground hits.
- **The rush is only for reach, and it leaves at once.** It gets you to a body you couldn't touch otherwise, and it earns nothing by itself. Leaving late climbs no better, and the first return then waits 88 ticks instead of 47 (*toy*). So there's nothing to ask Orb.
- **A return nobody meets needs no chasing.** A flying body in Pile-On is a broken enemy: already beaten. It lands, lies through its ground window, and it's down, wherever that is. It never gets up and never comes back.
  - The pack stopped counting it when it broke, so the fight is where you are. The next wave waits only for it to lie down.
  - An enemy that isn't broken flies 1 to 3 bh from a hit and comes back by itself, as today. In 2v2 (C9), a launched fighter gets up and comes back like any fighter.
  - So the picture never goes after it. You hear it land, from its side.
- **A rush that set off in time counts,** even if the juggle's clock runs out on the way. It never blocks your partner's hit.
- **Rings:** on one shared ring all of this works. On two, shots and beams cross already, and the rush waits for C10.

The juggle's 1 bh ceiling stays for every other send. A return at your partner isn't cut level by it, because its line is already the flat one. A pass is a launch, so the ceiling never touched it.

## 5. Orb's four pay-offs

| Pay-off | You press | What happens |
| :--- | :--- | :--- |
| **Send it back** | X or Y, pointed at it | You hit it back at your partner, faster than it came. If it's out of reach, you rush to it first |
| **Spike it** | B or the down strike | It goes into the ground. **One your partner sent goes in harder,** through a low tower's roof, where a plain spike sticks in it (*arithmetic*). The crater follows its speed, up to the slammer's tier |
| **Beam it** | RB and the right stick | It's thrown along the beam into whatever is behind it, and your partner can meet it there |
| **Tackle it** (Orb: "a fighter collides in a spear-tackle with an enemy launched in an arc just sounds exhilerating") | **Hold** the grab, pointed at it | You fly to it and carry it on at half your speed, it in front, until you let go, 90 ticks pass or a wall ends it |

**The beam's aim leads.** The 15° assist centres on where the body will be when the beam gets there, then the beam flies straight. If someone moves the body after you fire, you miss. Without the lead, a stage-1 beam at 30 bh arrives when a juggled body has moved about the beam's own width, and a pass has moved further.

**The tackle's rules** (with Controls' read, `docs/controls/pending/reads-2026-12-21/spear-tackle-on-a.md`):
- **The press starts the flight at once. The grip closes on contact, never before the 10th tick, and only if you're still holding.** Let go first and it drops, with the grab's usual 90-tick lockout. So mashing never lands one, and holding never feels late. This stays even if Orb picks the late rush: that wait makes room for the next return, and a tackle has none.
- **Pointed at means the left stick within 45° of it.** With the stick at rest the grab stays refused, and so it does while you're charging a blow. With guard up, in the energy stance or with the right trigger held, the button keeps the job it has.
- **"The grab" is the action, not a letter.** It's A on the default pad, LB on the Simple pad and I on the keyboard, so prompts name the player's own button. One press is one try.
- **For players who can't hold a button,** the tap finishes the tackle. That's a setting, and Accessibility weighs it.
- **Letting go ends the carry, and your stick picks how,** as every carry does: down is a spike, across or up is a throw. The stick alone doesn't end it, because it's already pushed when you grab. An attack button lets go too, and is the same throw.
- **A throw keeps the carry's speed** (§2). Out of a carry at 1,750 it leaves at about 2,145 onward, or 1,445 if you throw it back over your shoulder (*arithmetic*). The toy had it at 278, which looks like dropping them. Thrown within 45° of your partner, it's aimed at them.
- **The pair flies straight.** You're flying, so it doesn't fall.
- **At a building the enemy meets it by `SimMeet`.** If they go through, you go through behind them. If not, you stop at the face. At the ground both of you land in the crater.
- It counts as one of the six hits. Your partner's beam drives the pair on and never hurts you.
- A fighter who's tackled keeps the grab's ways out (`grapple.md` §3 and §4). Legal's g03 holds: in view every tick, at most 3 bh a tick.

**Showboating** (Orb: "more flashy rallies"): a rally's trail and hits grow with its speed, and four returns is a moment for a voice line.

**The pay:** when one player breaks an enemy and the other finishes it, **both get the finisher's energy.** That's 2 for fodder and 4 for the rest, plus 2 for a slam.

## 6. Later: a real fighter as the victim (2v2)

- From the top of a launch, the launched fighter can guard (half the hurt, half the push) or burst (30 ki, breaks the launch and shoves everyone near).
- One partner pay-off per launch.
- A 1v1 doesn't change. The rest is written when C9 starts.

## 7. Knowing a pass is coming

**One test for every tell:** your partner sent the body (§2), and you can still get to it. It fires once per change of hands. Nothing tells you about a body you can't reach.

**It starts on your partner's hit, not when the body comes into view.** At 16 bh a return at the cap is on your screen for only 0.25 s (Camera), and a person needs about 0.33. **The cap stays at 2,500 all the same:**
- **You don't have to hit it on its way in.** You can hit it as it goes past, or turn round and catch it. The last press that works comes about 41 ticks after your partner's hit, at every distance (*toy*).
- **Seeing it late still works.** Two scripted players who react 34 ticks after the hit, which is about when somebody with no tell would press, finish every rally from 8 to 24 bh apart. At 46 ticks it's still 97 in 100 or better. A cap of 1,800 kept no more rallies going (*toy*: my run on a copy of Research's page, 200 serves a row).
- **But a script has nothing else to do,** and a player has a pack round them. So the plain tell (the whoosh, the pad tick and the pointer's pulse) lands with C1, when returns first go over 1,800, instead of last. On the first copy they leave at 963, on screen for 0.7 s at 16 bh, and need no tell.
- **If people still miss them,** slow only the returns aimed at a partner, to 1,800. The cap itself stays, because spikes, throws and beams use it too.

| Who | The piece |
| :--- | :--- |
| **Audio** | A whoosh from the body's side, louder as it comes. The rally's hits climb |
| **Controls** | One pad tick, quieter while you're mid-blow, clearly unlike the target tap |
| **UI** | The partner pointer at the screen's edge pulses. **The first three times, the attack button's picture shows beside it,** then never again. A "Co-op hints" switch turns it off or back on. It appears and goes in one tick |
| **Camera** | **On your own screen,** your picture moves only for your own press. On a shared screen, the shared picture already frames both of you. |
| **Narrative** | A call on the pass and one on the catch, under the bark limits, by the Voice Lines Director |
| **Accessibility** | Each tell works by sound alone or by rumble alone, and the pulse passes Reduce flashing |

## 8. Online

- Everything runs in the sim from both players' inputs. No new input bits.
- Tells and voice lines wait for confirmed ticks. Your own hit doesn't.
- **The shortest window is a light's arc, 40 ticks.** Four times Netcode's delay is 8 ticks on LAN and 24 online up to about 120 ms, so it fits. At 400 ms short arcs don't fit, and passes do.
- `rollback_check` gains a rally with a late input.

## 9. Pieces

About 1M tokens is one session with its gates. Sizes are guesses until the owner quotes.

| # | Piece | Owner | Size | Waits on |
| ---: | :--- | :--- | ---: | :--- |
| C2a | A beam takes a flying body with it: one push by its stage (shots already move one) | Encounter | 1M | Nothing |
| C6 | The beam's lead, and seekers on known paths (§17) | Simulation 1M, Encounter 0.5M | 1.5M | Nothing |
| C8 | Both get paid, the feed line, QA's counters | Encounter, QA | 0.5M | Nothing |
| C3 | Hit until it lands; a change of hands starts fresh, counts 3.2 times and goes at your partner; a charged strike slams only when it's pointed down; a body you've sent to your partner is theirs until they touch it or it lies still. Six places in the code choose a body, and each has to skip your partner's | Encounter | 1.5M | Nothing |
| C4 | The pass's arc in the planner | Encounter | 0.5M | Nothing |
| C1 | The flying-body rule (`flying-body.md`): the speed a return keeps, which makes a rally climb; and the drive on a smash | Simulation 2.5M, Combat 0.5M | 3M | Nothing |
| C5 | The rush, for reach only | Encounter 1M, Simulation 0.5M | 1.5M | C1, C3, game speed (Part D) |
| C7a | The plain tell (§7): the whoosh, the pad tick, the pointer's pulse | Audio, Controls, UI | 1M | C3; lands with C1 |
| C7b | The rest of the tells, the button's picture and the showboating | Audio, UI, Camera, Voice Lines, VFX | 2M | C5 |
| C11 | The spear tackle | Encounter 1M, Simulation 1M, Combat 0.5M, Animation 0.5M | 3M | C1, C5 |
| C9 | 2v2 | Simulation 2.5M, Encounter 1.5M, Combat 0.5M, QA 1M | 5.5M | The cross-fight resolver |
| C10 | The rush across two rings | Simulation | 1.5M | The rings' first cut |

**Order,** after Orb's notes from the LAN copy:
1. **The beam:** C2a, C6 and C8, about 3M. It's the pay-off Orb named that doesn't exist at all.
2. **The cheap half of the rally:** C3 and C4, about 2M. It's a real back and forth inside 18 bh, fast but not yet climbing. Orb and Orb 2 can feel whether it's fun before the big pieces are paid for.
   - **Level is fine as a first step.** Every medium return leaves at 963 (*toy*), three times a plain hit and faster than a tap's pass.
   - **One line keeps a hard pass from coming back soft:** until C1 lands, a return never leaves slower than the body came, up to the cap. Without it a level 3 pass at 1,577 comes back at 963. C1's own rule then replaces it.
   - **So the question for Orb on that copy** is whether passing back and forth is fun, not whether it gets faster. They're told the speed comes next.
3. C1 with C7a, then C5, C7b and C11. Pile-On comes to about 15.5M in all.

**Cut in the seventh:** the beam's push every tick (C2b), heft by kind, the 8 bh ceiling, the press that chose a pass for you, and the setter's separate bonus.

**Switches:** `coop.enabled` in `horde.json`, off on main with a trial row. The rule has its own, in `flying.json`.

## 10. QA, and rulings this changes

**Read before building:** how far apart two players are at each break; how many breaks a run are launches toward the partner.

**With the switch on** (Pile-On, two pads, Orb's state):

| Row | Target |
| :--- | :--- |
| Switch off: the match's hash | Unchanged |
| Solo hits, and hits on a body at rest, that don't fly today's distance | 0 |
| Hits multiplied on a body your partner didn't send last, or after only a bolt of theirs | 0 |
| Returns that leave at least a quarter slower than the one before (up strikes left out) | Under 5 in 100 for players who time it |
| X, Y or B presses that hit a body the presser has sent to their partner, before the partner touches it or it lies still | 0 |
| Rallies that stumble with one masher and one good partner, and with two mashers; the stick at rest and held toward the body; and with one player holding and letting go of the right stick blindly beside a good one, at both rhythms below | Under 5 in 100 each |
| In a real wave, two players who hold and let go blindly against two who start the hold for the body. **The blind pair plays two rhythms:** fast (hold 14 ticks, let go for 4) and slow (hold 13 of every 36), because the toy's answer depends on which. Rallies that reach the fourth return, the speed of the third, and the health each pair loses | Reported for each rhythm. If the blind pair does as well on all three at either one, §2's first lever comes in |
| Charged strikes at a body in the air, by level | On your own body, 1, 1.5 and 2 times a heavy's send. On a body your partner sent, a heavy's at every level |
| Passes and returns nobody touched before they lay still | Reported |
| Charged strikes not pointed down that slam (before the cap); throws onward that leave slower than the carry, the cap aside | 0; 0 |
| Speeds over the cap; launches the cap cut | 0; 0 |
| Passes tried, and passes the partner hit | Reported |
| Rallies: how many, the longest, and the speed of each return | Reported |
| Rushes that missed a body nobody else touched | 0 |
| Presses that went to a far body the player didn't point at | 0 |
| X or Y returns not aimed at the partner, or that rose higher than their line needs | 0 |
| Rallies 20 bh apart or more that climb at least twice | Reported beside the toy's |
| Bodies a beam touched that left it sideways | 0 |
| Tackles landed by a masher of the grab; grabs with the stick at rest that flew | 0; 0 |
| Beams at flying bodies from 20 to 40 bh, stage 1, that touch | At least 70 in 100, with today's aim beside it |
| The plain tell, before the last press that still hits the body | At least 20 ticks |
| Bodies nobody met that got up again, or that the picture followed | 0 |
| Tells for a body out of reach, on unconfirmed ticks, or more than one per change of hands | 0 |
| Your own screen moved by your partner's action | 0 |
| Solo runs, switch on against off: hits per juggle, wave length, body lost | Reported; the body lost stays in 20 to 45% at Medium |

**Rulings it changes:**
- 12-20 §2: its slam (B or the down strike) is now what the game does, so a charged strike pointed elsewhere sends. The 45-tick window goes, and the 2.5 s and the 0.85 start again on a change of hands. The slam adds the body's fall, and a partner can catch it before it lands. A return at your partner isn't levelled by the ceiling.
- 12-20 §5: beams move broken bodies, and both players are paid.
- 12-21 §1: a slam's crater follows its speed, up to its tier.
- 12-21 §2: a partner's blow drives a smash.
- `grapple.md`: the tackle can meet a flying body, and a throw out of it keeps the carry's speed.
- `two-v-two.md` and `control-rules.md`: with C9 only.

# B. The beam clash

**Orb, 21 December:** "beam struggles are pretty rare in the current version just because of the timing, while a deflect could be cool, I'd prefer to keep them straightforward and dramatic. satisfying, dramatic, direct beam confrontations should be what we're aiming to provide players with."

## 11. Why clashes were rare (measured)

Encounter's B0 (`docs/director/b0-clash-misses.md`) replaced my guesses:
- **The window was the stream.** A beam is a stream flying from the shooter's hands. Once its tail had passed you, your answer had nothing to meet. At stage 1 from 10 bh you had 5 ticks after the fire.
- **Your answer was never knocked out** by the beam it was answering.
- **The computer mostly didn't answer.** 19% of beams at Medium met another, and 10% of its answers were started and never fired.

## 12. What changes

**B2, clashes that happen: built and parked** (`docs/director/pending/b2-answers/`). Rendering's look gate said no as parked (`docs/rendering/pending/b2-look/`): the first beam ran out before the answer came, so the clash lit up out of empty air. **Point 3 is re-ruled for it (21 December). One rule covers it: a beam that's waiting for an answer always has its shooter's hands behind it.**

1. **You can answer under fire.** Already true.
2. **An answer fires straight back along the incoming beam** when you aim within 15° of it. Aimed elsewhere, it passes.
3. **The catch.** Press an answer while the beam is **still pouring,** and it stops at your hands and **keeps pouring until your answer fires.**
   - **The time to press is the pour.** Stage 1 pours 0.55 s (33 ticks), up from 0.33 s. Stages 2 and up keep theirs (36, 54 ticks and longer).
   - **Your charge doesn't come out of it.** The catch starts at your press. A stage-1 answer then fires 19 ticks later, and the beam is still there.
   - **How long it waits: 30 live ticks of charging from the catch,** or the beam's normal pour if that's longer. That's enough to reach stage 2 (28 ticks). Let go inside it and the pour holds through your tell as well. Hold past it and the catch lets go: the beam flies on, and you're hit and launched as today. This replaces `catchTicks`, so nothing ever waits with no hands behind it.
   - **The shooter's aim is locked on you while caught,** and the longer pour costs them no energy. Anything that stops their beam today still does.
   - **You never take more than the whole beam,** however long it pours.
   - **Pressed after the pour ends, today's rule stands:** your answer still meets the beam if any of it is still on its way to you.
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

Hard wasn't read. These are computer against computer, **as parked.** With point 3's new catch, the window should read about 33 ticks at stage 1 from 10 bh and the clash rate may slip (*arithmetic*). Encounter reads both again.

**Is 33 ticks enough for a person?** Yes, on paper. It takes about 20 to see something and press (Combat), which leaves 13. And the shot isn't the first sign: the shooter's hands light up at least 20 ticks before it, and a press in that time meets too. On main a stage-1 beam from 10 bh gives you 5. If Orb still finds clashes rare, stages 1 and 2 both go to 0.65 s.

**What the longer pour does to someone who isn't answering:**
- **The same damage, spread out.** 40% lands with the front and 60% is shared across the pour, up to the same whole (`touch`, `beam_space.gd`). Dash out partway and you take less than today.
- **Stay in it and you're launched 13 ticks later than today.** A dash still gets you out.
- **The shooter is committed for 13 ticks more,** so a beam that misses is easier to punish. That's fair for the cheapest beam.
- It carves nothing extra along a steady line, because each place is carved once a beam.

**All of it sits behind B2's switch,** the longer pour included, so off is still main to the bit.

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
| B0, B2 | Why, and clashes that happen | Encounter, with VFX's and Rendering's halves of the look | Built; the new catch is about 0.5M | The look gate, again |
| B1 | The push, the drain, the surge | Encounter 2M, Combat 0.5M | 2.5M | Orb feeling B2 first |
| B3 | The burst | Encounter 1M, World 0.5M, VFX and Audio 1M | 2.5M | B1; C1 for the throw |
| B6 | Who's winning, from the point's speed and side | UI, VFX | 0.5M | B1 |
| B4 | Breaking a clash for your partner | Encounter | 0.5M | B1 |
| B5 | Two beams on one point | Encounter, Simulation | 1.5M | B1, Orb, Legal |

## 14. Clash QA

- **B2's rows run again on the new catch:**

  | Row | Target |
  | :--- | :--- |
  | Answers pressed 0 to 20 ticks after the shot, stages 1 to 3, 10 to 60 bh | All 144 meet, as before |
  | Latest press that meets, stage 1, 10 and 20 bh | At least 32 ticks |
  | The same, any range and stage | Never earlier than main's |
  | Ticks a caught beam has nothing lit between the two fighters | 0 |
  | Damage of an unanswered beam on a free fighter | Main's whole, within 1% |
  | Damage a beam does in a match, answered or not, B2 on against off | Reported; over 10% more comes back to me |
  | Clashes a match, Easy, Medium and Hard | 2.5 to 6. Under it, that level's fire-back goes up 0.05, once |
  | Beams that miss and are punished; buildings fallen | Reported |

  Then a person playing.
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
