# What the Rally Toy found

Research & Prototyping, 2026-12-21. For the EP and Game Design, on `docs/design/co-op-setups.md` sections 2 to 5.

**How this was found.** Two computer partners played the toy's one law thousands of times (`lab.mjs`; the tables are in `lab.txt`). They react in a third of a second (20 ticks), aim within 20 degrees, and never lose sight of the body or forget to press. **So this says what the rule allows, not what is fun.** Nobody on the team but Orb's stand-in had played it when this was written. "bh" is a body height; speeds are the game's units a second.

**The law has changed since, and so has the toy.** Everything from here to the heading [The law since](#the-law-since-the-seventh-and-ninth-cuts) is about the law the toy began with, the sixth cut's. Game Design has replaced it. **For the law that stands, start there.** The page plays that one now.

## The answer

1. **The rally works, and the numbers on the page can stay.** At Game Design's first values it goes 820, 1,560, 2,120, 2,400, then sits at the 2,500 cap for a hit or two, then ends in a spike. That is the "two or three returns that visibly climb" the page asks for.
2. **But only if two things the page leaves open are settled.** They matter more than any slider.
   - **A return must go at the partner.** The page says bearing decides the line (section 4). Played that way, the hits come from underneath, the body climbs to about 35 bh, the partner has to chase it from behind, and the speed falls back to 1,270. A fixed 30 degree rise, as today's heavy has, only works well if the players wait and stand about 36 bh apart, and even then it tops out near 1,800.
   - **The rush must not leave too early.** A flat-out rush meets the pass close to the player who threw it. The partners end up about 8 bh apart, and the next return is past before a person can press.
3. **Yes, pay-offs nobody wrote happen,** and at least three are worth doing on purpose.

## The fix we suggest

**Let the press claim the body, and let the rush leave late:** about 14 ticks before the meeting, while the body is still coming. Section 4 already says a press is judged when it is made. Same sliders, same partners, 24 bh apart:

| Players who press at once | Launch | 1st | 2nd | 3rd | 4th | Climbs at least twice |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Rush leaves at the press (the page) | 820 | 1,510 | 1,723 | 1,554 | 1,536 | 64 in 100 |
| Rush leaves late | 820 | 1,557 | 2,116 | 2,394 | 2,500 | 99 in 100 |

It also forgives slow hands. At 30 ticks, a slow player or a far-off connection, the rally still climbs 96 times in 100, against 19 for the rush that leaves at once. Both were switches on the first page. The late rush still is, folded away.

The cost: the player waits a moment between pressing and flying. Whether that feels like patience or like lag is the first thing hands should tell us.

## Where rallies grow, die, and never stop

Both players aim at each other and let it come, 24 bh apart. A "climb" is a return at least 8 in 100 faster than the hit before it.

| (the page's value) | Dies: half the rallies or more get fewer than two climbs | Grows two or three times, then ends | Climbs once or twice, then three or more flat hits at the cap |
| :--- | :--- | :--- | :--- |
| **Keep, head-on** (0.6) | 0 to 0.2 | **0.4 to 0.6** | 0.7 and up |
| **Striker's share** (0.25) | 0 to 0.1, and 0.6 and up | **0.15 to 0.25** | 0.3 to 0.4 |
| **Cap** (2,500) | 1,500 | **2,500 and up** | 2,000 |
| **Weight** (1) | 0.5 to 0.75: it outruns the partner | **1 to 3** | |
| **Hits** (6) | 1 | **2 or more** | |
| **Time** (2.5 s) | 0.5 s | **1 s or more** | |

- **The page sits at the top edge of the good band** for both keep and share. A little less of either still climbs, with fewer flat hits at the end. A little more flattens it.
- **How far apart:** at 12 bh two rallies in three die or worse, whatever the switches. They need about 20 bh.
- **Never stops:** not with either limit on. Each of the two is enough alone. With both off, about half the rallies are still going after 20 returns.
- **The cap doesn't end a rally** (section 2 says it does). It flattens it. The hit count or the clock ends it.
- **The higher caps are never reached.** On real arcs a rally tops out near 2,530, so 3,000 and 3,500 change nothing at tiers 3 and 4 unless those tiers also fly or hit harder. The toy does not model that.
- **Mashing loses.** A masher keeps chasing their own hits from behind, where the body keeps nothing. The rally peaks lower and drops back to 395. No rule was needed for that.
- **The pace:** about half a second from hit to hit, and a third of a second of that is the player seeing it. There is little to spare, so the sound and rumble of section 7 are not decoration.

## Pay-offs nobody wrote

The sums have one place where a hit changes the body, and nothing in them looks at what came before. The check script holds them to that. Then 1,000 serves were played with random presses.

From Game Design's list of six, four came up by themselves: bolts keeping it up (4 serves), a tower giving a pass back to a player (5), a body hit into the partner's beam (75), and beams crossing (189). The fifth, a high pass spiked deeper, is true but small (below). The sixth, the rescue, needs a crowd, which the toy hasn't got.

**Not on that list.** The first three were then staged on purpose:

| | What happens | Random serves that showed it |
| :--- | :--- | ---: |
| **The ram** | A tackle alone, at 1,750, sticks in the tower. A partner's beam in the back drives the pair to 2,500 and it goes clean through | 130 had a beam driving a tackled pair; we did not count how many went through the tower |
| **The far side** | A wound-up beam puts it through the tower at 1,495, and a partner waiting beyond hits it back at 2,140. The stand-in pictured this one, and section 5 allows for it | 12 |
| **The drop and lift** | Spike it down at a partner, who sends it back up. The highest the toy gave: 79 bh | 14 |
| **The steal** | A partner knocks it out of your tackle | 188 |

## For Game Design to settle

1. **The aim of a return** and **when the rush leaves** (above).
2. **Weight barely matters after the launch.** Only the blow's own push is divided by it. A body three times as heavy still comes back at 821, 1,127, 1,324. If a bruiser should feel heavy in a rally, divide the striker's share by weight too: then it is 384, 479, 604, and it still climbs.
3. **"A tower returns a pass the way a partner does"** holds only for slow bodies. From 1,500 up a low tower catches it or lets it through. Launches bounce back, rally hits don't.
4. **"A high pass spiked goes deeper"** is true but hardly visible. From 8 bh against 2 bh it lands only 6 in 100 faster, because the spike's 2,000 swamps the fall. Diving on it from above adds far more, and reaches the cap.
5. **Two readings of a spike.** Section 5 adds the fall the body already has; section 2 says a hit from behind replaces it. The toy adds it.
6. **Two readings of a spoiled rush.** Section 4 says both that it meets the new path if it can, and that it ends short. The toy does the first, and ends short once the body is behind.
7. **A beam lets fast bodies slip out sideways.** A launch at 820 is carried. A rally hit at 1,500 crossing the beam is inside it for 9 ticks, and at 2,500 for 6. If beaming a rally should work, the beam has to take off some sideways speed: a tenth a tick holds the 1,500 body, and a fifth holds the 2,500 one.
8. **Does gravity pull on a tackled pair?** The page doesn't say. The toy says no.

**For Camera:** a rally aimed at the partner usually tops out at 8 to 12 bh, so half of them or more pass the first ceiling of 8. The drop and lift goes far past it.

## What only hands can tell

- Is a rally fun, or is half a second a hit too fast to enjoy?
- Does the late rush feel like timing, or like lag?
- Does the climb read at all, without the numbers underneath?
- Do people find the ram by themselves?

Guesses of ours, where the page has no number: the beam's shove (60, 80 and 100 a tick by stage), plain flight at 1,400, a stop of 6 ticks and a recovery of 12 after a hit, and the tower's size.

## The law since: the seventh and ninth cuts

Added the same night. `lab.mjs --law 7` plays the seventh cut (cc84adb70) and `--law 9` the ninth (a923f7c7d), built from the first law in `first-law.js`. The tables are in `lab-7.txt` and `lab-9.txt`. The eighth cut kept the seventh's rule for what a return earns, so it has no table.

**The short answer**

- **The seventh cut, as written, doesn't climb.** One return is hard, then the rally slows down. A late rush doesn't save it.
- **The ninth cut does,** at every distance from 5 to 30 bh, whether the players stand or rush, and the sixth hit ends it.
- **Let the rush leave at once.** It ends up as fast as leaving late, and the first return comes sooner. There's no question left for Orb here.
- **3.2 is right.** So is anything from 2.8 to 3.6.

Mediums, players 24 bh apart who press as soon as they see it, any pass from a tap to level 3 (200 serves a row):

| | Pass | 1st | 2nd | 3rd | 4th | 4th at least a quarter faster than 1st |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Seventh cut, as written | 1,187 | 1,184 | 944 | 801 | 744 | 6 in 100 |
| Seventh, with three changes of ours | 1,187 | 1,124 | 1,458 | 1,692 | 1,874 | 100 |
| **Ninth cut, rush leaves at once** | 1,187 | 1,316 | 1,780 | 2,013 | 2,187 | **100** |
| Ninth cut, rush leaves late | 1,187 | 1,295 | 1,685 | 1,982 | 2,154 | 100 |

**Why the seventh died.** Only a rush was multiplied, and a rush only starts beyond lunge reach, about 18 bh. The first rush leaves the two close together. At the next press the body is only about 7 bh away, so that return is a plain lunge. Combat found the same on paper. Flying faster between hits doesn't cure it, and neither does a shorter lunge. It took three changes at once: always rush at a partner's send, leave late, and send it off low.

### The ninth cut, near and far

On open ground, 100 serves a row. "Climbs twice" is strict: the 2nd and 3rd returns are **each** at least 8 in 100 faster than the one before.

| Body heights apart | 5 | 8 | 12 | 16 | 24 | 30 |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Mediums, climbs twice:** they stand and let it come | 37 | 40 | 64 | 77 | 100 | 76 |
| they rush, leaving at once | 49 | 67 | 75 | 80 | 83 | 85 |
| they rush, leaving late | 49 | 67 | 75 | 80 | 92 | 100 |
| **Lights, climbs twice:** they stand | 21 | 35 | 53 | 68 | 90 | 74 |
| they rush, leaving at once | 33 | 44 | 48 | 63 | 67 | 71 |
| they rush, leaving late | 33 | 44 | 48 | 63 | 81 | 99 |
| **Returns a quarter slower than the last,** in 100 | 0 | 0 to 1 | 0 | 0 | 0 | 0 |
| **Ticks until it's on your partner,** after the 1st, 2nd and 3rd return (mediums, at once) | 22, 16, 24 | 23, 21, 23 | 25, 26, 27 | 28, 28, 31 | 30, 28, 34 | 32, 29, 34 |

- **The duds are gone.** The 395s after a 2,500 came from giving a body hit from behind none of its speed. Reading the kept speed against the line of the send cures it.
- **A low score up close isn't a dead rally.** All of them still reach four returns, and mediums still go 1,379, 1,834, 2,029, 2,210 at 8 bh. The first step is so big that the next one is often under 8 in 100. Lights climb clearly once and then creep.
- **Nothing arrives too fast to answer, but close up you hit it on its way past.** Seeing it and pressing takes about 20 ticks and the swing 13 more. At 16 bh or less the body has reached you by then. It can still be hit: the last press that works is typically 41 ticks after the send or later, at every distance. It just means turning it round rather than meeting it.
- **Slow hands are fine.** At 36 ticks to see and press, 81 in 100 climb twice at 8 bh and 95 at 12, better than quick hands.
- **Standing 30 bh apart, one rally in four never starts,** because a tap doesn't carry that far.

**Why late stops mattering.** The bonus comes from whose send it was, so where the two players meet costs nothing. Up to 16 bh there's no rush at all. Beyond that, late splits the same climb into evener steps, which is all the 92 and the 100 above say: by the fourth return both are within 3 in 100 of each other. And it makes the first return wait, 88 ticks after the pass against 47.

**The number.** Mediums, climbs twice at 8, 12 and 24 bh: 52, 54 and 66 at 2 times; 67, 75 and 83 at 3.2; 70, 84 and 93 at 3.6. At 4 the fourth return sits at the cap, and at 5 the second does.

**What else it does**

- **The sixth hit ends a rally.** The 2.5 seconds never do, because every change of hands restarts them.
- **It climbs without sitting at the cap.** Mediums reach about 2,330 at the sixth return, lights 1,765. Heavies sit at 2,500 from the third.
- **C3 without C1 is a level rally:** every medium return leaves at 963. The keep is what makes it climb, as the page says.

### The toy, on the ninth cut

The page plays the ninth cut with the three things the tenth (74c352658) added: a throw out of a tackle keeps the carry's speed, your own pass isn't yours to hit again, and a hold toward your partner is aimed at them. With those three off it matches the lab's ninth law tick for tick.

- **The best hit is no longer the worst one.** A script pressed real keys in the page, a third of a second after each send, flying sideways as it pressed. In nine rallies every return was within 5 in 100 of the last or faster, and the seventh hit slammed it at 2,500. A slam at the cap is the pay-off the end of a rally needed.
- **You can see the climb.** Fighters are drawn about 47 px tall, up from 29, because the players start 16 bh apart and the picture holds them closer. The body's trail is the colour of whoever sent it, and grows from about 1 bh to 8.
- **One masher no longer spoils a rally.** The tenth cut's rule only did half of that. The eleventh's does it, and the page plays it now (next section).

### Whose body it is: the eleventh cut's rule

"A body you've sent to your partner is theirs until they touch it or it lies still." Tried on the page, 200 serves a cell. **Stumbles in 100 rallies** (a return at least a quarter slower than the one before), by how far apart the players start:

| Body heights apart | 5 | 8 | 12 | 16 | 24 | 32 |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Both time it:** all three rules | 0 | 0 | 0 | 0 | 0 | 0 |
| **One mashes, stick at rest:** tenth cut | 80 | 66 | 28 | 6 | 53 | 65 |
| the new rule | 0 | 0 | 0 | 0 | 0 | 0 |
| **One mashes, stick held toward the body:** tenth cut | 97 | 99 | 100 | 91 | 32 | 36 |
| the new rule | 2 | 2 | 0 | 4 | 8 | 9 |
| the new rule, and 2 bh for 5 | 0 | 0 | 1 | 0 | 0 | 0 |
| **Both mash, stick held:** tenth cut | 33 | 0 | 0 | 23 | 12 | 20 |
| the new rule | 57 | 30 | 35 | 26 | 31 | 4 |
| the new rule, and 2 bh for 5 | 0 | 0 | 0 | 0 | 0 | 0 |

- **The rule is right.** With the stick at rest it ends every stumble at every distance, and players who time it notice nothing.
- **With the stick held, it needs a second change.** Within 5 bh of each other there's "no room for a return", so the hit goes along the blow's own line. Two people flying at the body are nearly always that close, and often past it. A hit from behind then sends it on the way it was already going, at a flat 963, and the climb is gone. The new rule makes them take turns, so it happens more.
- **At 2 bh it stops,** for people tapping two, three or five times a second. 3 bh nearly does. So the page plays 2, and Game Design has ruled 2 since (thirteenth cut). It's one number, `close`.
- **What 2 costs.** The double-team smash, both of you hitting it the same way, then only happens when you're almost on top of each other. And two mashers now climb as well as two who time it: 1,467 to 2,197 by the fourth return at 24 bh, against 1,206 to 2,153. Timing earns nothing extra; choosing still does (the spike, the beam, the wall).
- **A rally can still end early** when one masher starts 24 bh away or more and flies after their own pass: 7 to 10 in 100 stop before the fourth return.
- **The price of the rule:** if the partner lets one send in four go by, 38 rallies in 100 end before the fourth return, where the masher used to save them all with a plain hit.
- **A slow partner beside a masher** (36 ticks) still gets stumbles, 26 to 55 in 100, down from 85 to 100. The body lands once before they reach it. That's the landing, not the masher.

**The lab's masher was wrong, and Game Design used it.** It aimed dead at the partner whenever the two were close, which no press does, and with the partner right below, that aim became an accidental slam. So two figures on the co-op page don't stand: "none stumble" with the stick held, and "28 rallies in 100 end before the fourth return" for two mashers. Pressing as a key presses, none of theirs end early. They stumble instead, as above. The older mashing tables in `lab-7.txt` and `lab-9.txt` have the same fault.

**Not tried:** pushing the stick up or down as well as sideways, because up and down are different hits here. The right-stick strike that overrules the rule is in the next section. You can tackle, shoot or beam your own pass, as Game Design has ruled since. Your shot or beam leaves it your partner's; a tackle makes it yours.

`node prototype/rally-toy/lab.mjs page` prints the tables (`lab-page.txt`). `--page <file>` runs another copy of the page: the tenth cut's rows are the page at commit 6d46e538e.

### The charged return: the thirteenth and fourteenth cuts

Hold the right stick toward your partner for 12 ticks as the body comes, let go, and the return is a heavy. On the page that's one key, Charged hit. After you let go, the blow still takes its own time: 10 ticks to wind up and at least 3 to fly. Open ground, any pass, 200 serves a cell (`lab-charged.txt`).

**It pays what Game Design hoped.** Speed after each return, players 12 bh apart:

| Both players | 1st | 2nd | 3rd | 4th | 5th | 6th |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| charge it | 1,667 | 2,304 | **2,500** | 2,500 | 2,500 | 2,500 |
| tap mediums, timed | 1,362 | 1,818 | 2,023 | 2,193 | 2,274 | 2,330 |
| mash mediums | 1,494 | 1,886 | 2,043 | 2,215 | 2,232 | 2,350 |

At 24 bh it's the same shape: 1,482, 2,141, 2,500. If only one of the two charges, the pair reaches the cap on the fourth return.

**A player gets one off every time, if they wait for the full hold.** That's 100 in 100 from 8 to 32 bh, for quick, middling and slow hands (12, 20 and 36 ticks).
- **Starting the hold early costs nothing.** The returns come as fast as with taps, about 38 ticks apart at 12 bh.
- **Starting it when you see your partner's hit costs 7 to 15 ticks a return.** The body has gone further by the time you reach it.
- **Letting go too soon still sends it,** as a medium. Players who start on sight and let go as the body arrives nearly always get that at 16 bh or less, and 17 to 39 heavies in 100 from further out.

**It rewards planning, not timing.** Letting go the moment the hold is full works as well as waiting for the body, because the lunge flies out to meet it. What pays is having started the hold. Game Design is content with that until QA has measured it in a real wave, and the hold stays at 12 ticks.

**So two people can do it without looking.** They hold for 14 ticks and let go for 4, over and over. They reach the cap by the third return too, with no stumbles. A slower rhythm does worse: holding 13 ticks of every 36, they stumble in 20 to 37 rallies in 100 at 8 to 16 bh, and 4 to 6 from further out. In the game it costs energy, and a strike at nothing is a swing. The toy has neither, so **those two would have to be what makes experts beat mashers.** We haven't measured whether they do. QA will, in a real wave (`co-op-setups.md` §10).

**The rule about your own pass had a hole, and Game Design has closed it.** In the thirteenth cut, a right-stick strike pointed at your own pass could hit it. But your pass is flying at your partner, so every strike aimed at your partner was pointed at it, and one player working the right stick without looking spoiled a good partner's rally again. **Now a strike pointed at your partner, within 45 degrees, never hits a body that's already theirs.** Pointed anywhere else, it still can. Stumbles in 100 rallies:

| Body heights apart | 8 | 12 | 16 | 24 | 32 |
| :--- | ---: | ---: | ---: | ---: | ---: |
| **One holds and lets go blindly, one charges it properly:** thirteenth cut | 54 | 57 | 50 | 6 | 1 |
| the rule now | 0 | 0 | 0 | 0 | 1 |
| **One flicks the stick, one taps mediums, timed:** thirteenth cut | 23 | 37 | 56 | 8 | 5 |
| the rule now | 0 | 0 | 0 | 1 | 1 |

At the slower rhythm, one blind player beside a good one stumbles in 0 to 3 in 100. The page plays the rule now. `takeBack: true` is the thirteenth cut, for the lab. On the page a charged hit only goes toward your partner, so striking your own pass up, down or away is **not tried here**.

**A pack blow in the middle delays the return; it doesn't lose it.** It lands on whoever is due to hit, 6 to 30 ticks after their partner's return:
- **They hold again for the full 12:** still a heavy, 100 in 100, but 23 to 34 ticks late.
- **They take what they have when the body arrives:** a medium, 14 to 20 ticks late, the same as someone who only taps.

**Blow after blow is what ends a rally.** Rallies in 100 that stop before the fourth return, 16 bh apart, by how often a blow lands on each player:

| | never | every 4 s | every 2 s | every second |
| :--- | ---: | ---: | ---: | ---: |
| tap mediums | 0 | 1 | 10 | 35 |
| charge it | 0 | 14 | 33 | 64 |
| charge it, and take a medium when late | 0 | 7 | 19 | 46 |

So it does take a cleared space or a partner covering you, as the co-op page says. With a blow every 2 seconds the rallies that last still reach the cap, on the third return, or the fourth for those who take a medium when late.

**What the lab's pack is.** The blows fall at random and always land. They spoil a hold or a swing and stun nobody, as in the game's code, and the player starts again after 20 ticks. A real pack winds up first, so people will dodge some. How often a blow lands on a player in a real wave isn't known here.

### For Game Design to look at

The tenth cut has since answered 1, 2, 4 and 5. The figures in 1 came from the lab's old masher (above).

1. **Mashing now works.** Two players tapping three times a second and looking at nothing get 1,433, 1,798, 2,004 and 2,143, and about 7 rallies in 10 still climb. On the first law a masher fell back to 395. That may be welcome in co-op, but it's no longer true that timing is what pays. One masher with a good partner is ragged: 92 in 100 have a return a quarter slower than the last.
2. **A heavy return can't happen in the game today.** A charged right-stick strike is thrown as a heavy (`horde.gd:661`), and any heavy on a body in the air is a slam (`horde.gd:724`). So the Heavies row needs a rule change, or should go.
3. **The ram survives. The far side needs a body already on its way.** A partner's stage 1 or stage 2 beam drives a tackled pair through a low tower. But a body at rest sticks in it even with a stage 3 beam. Already flying that way at 800, stage 2 puts it through, and the partner hits it back at 1,630.
4. **The drop and lift is nearly gone.** An up strike is today's again, so it lifts a spiked body 10 bh, not 79. Camera can stop worrying about it.
5. **A hit out of a tackle stops the pair dead.** Carried at 1,750, thrown at 278. The page doesn't say what a throw keeps.
6. **A building close behind a player spoils some rallies.** Fast returns stick in it or come off it. With a low tower 8 bh behind one of them, players 5 bh apart get a quarter-slower return 10 times in 100, against none in the open. Slow hands (36 ticks) at 8 bh lose half their rallies after two returns.

**From the first law, no longer true:** the slider table, the aim problem, the weight, the beam that lets fast bodies slip out, and "mashing loses". The pay-offs that came up by themselves still do, and the tower behaves the same.

**How far to trust it.** Computer players only, as above. They always answer and never turn away. The send table fixes the line, so rallies differ only by the pass, the distance and the reaction, and many rows come out near 0 or 100. The game's speeds are due to change (Part D), and then these need running again: `node prototype/rally-toy/lab.mjs --law 9` takes about two minutes.
