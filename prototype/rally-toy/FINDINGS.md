# What the Rally Toy found

Research & Prototyping, 2026-12-21. For the EP and Game Design, on `docs/design/co-op-setups.md` sections 2 to 5.

**How this was found.** Two computer partners played the toy's one law thousands of times (`lab.mjs`; the tables are in `lab.txt`). They react in a third of a second (20 ticks), aim within 20 degrees, and never lose sight of the body or forget to press. **So this says what the rule allows, not what is fun.** Nobody has played it yet except a script. "bh" is a body height; speeds are the game's units a second.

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

It also forgives slow hands. At 30 ticks, a slow player or a far-off connection, the rally still climbs 96 times in 100, against 19 for the rush that leaves at once. Both are switches on the page ("Two choices to feel"), so they can be judged by hand.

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
