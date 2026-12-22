# The first small set: lines that have earned a place

Voice Lines Director, 2026-12-21, on the EP's brief. For Orb's copy, **after** Orb has marked the round 3 rewrites. A plan: no data file is changed. **AI disclosure:** the lines come from Orb, from Claude and from Google Gemini, as marked.

**A line is in only if** Orb wrote it, Orb ticked it one by one (the October brawl sheet), or Orb liked it in a warm-up round. A line is held back, even so, if it would say something untrue at its moment, or repeats an idea the same fighter already has.

## The set: 39 lines

*O: Orb's own words. B: ticked on the brawl sheet (B* was Claude's draft, the rest Gemini's). W: liked in a warm-up round. R: picked on the rewrite sheet (Claude's drafts).*

| Moment (its name in the data) | Grist (13) | Loupe (11) | Orza (8) | Bolus (7) |
| :--- | :--- | :--- | :--- | :--- |
| First blow (`first_blow`) | First hit's mine! Show me what you've got! *B\** | This is the fight you wanted, right? *O* | - | - |
| Lands a heavy blow (`heavy_landed`) | I didn't mean to hit you that hard... *O* | Still grinning? Get up and try again. *B\** | Hahaha! Look at you bleed—what a gorgeous mess! *B* | Gotcha! My sensors say you're packed with protein! *B* |
| Takes a heavy blow (`heavy_taken`) | You're really strong! *O* / Ooh, felt that in my back teeth! Nice shot! *B* | You're not holding back, are you? *O* / That's your heavy hitter? Strictly third-rate. *B* / Where was that a minute ago? *W* | Oh, you dirtied the silk? That'll cost you a limb. *B* / We're going to break that hand. *W* | Hey, that's the steel arm! Bite the meaty one! *B* |
| Perfect block (`guard_caught`) | Try not to rotate your shoulder like that... *O* / Whoa, that one had real weight behind it! *B\** / There it is! I've got your timing dialed in now! *W, Gemini* | I'm not impressed. *O* | All that grunting just to wrinkle our cape? Tragic! *B* / Did you want something? *R* | Titanium plating, snack! Though your knuckles look real crunchy... *B* |
| Misses (`missed`) | Hey, you're fast! *O* / Clean slip! You read my shoulder, didn't you? *B* | You're agile, I'll give you that. *O* / Quit hopping around like a flea and trade with me! *B* | - | sensor timing needs recalibrating... *O* / Quit dodging! I'm burning more calories than you're worth! *B* |
| Launches the other man (`launch_given`) | I want to see your new technique... *O* / Don't tell me that's enough to keep you down! *B* / I've been wanting to try that one on you! *W* | Are we here to play games? *O* / I barely touched you. *W* / Don't smile at me like that. *W* | Petition denied! Crawl back if your legs still work! *B* / Get up, we want to do that again! *W* / Do that little squeal again! *R* | Gotta tenderize the tough ones! Don't crawl too far, lunch! *B* / Roll over, you missed a side. *R, slams only* |
| Caught in a long flurry (`flurry_taken`) | Faster! I'm just starting to see your timing! *B* | - | - | - |

**Held back, though ticked:**
- Loupe, "Stay buried in the rubble where you belong!" It was written for a launch into a skyscraper. The game says it on any launch, over open sea too.
- Loupe, "You're holding back, aren't you? Hit harder!" It is nearly his "You're not holding back, are you?", and one match could play both.

**"Roll over, you missed a side." waits for a slam.** The launch signal gives the speed and the angle but the picker reads neither, so today it would play on an uppercut too. UI adds a "downward only" rule, or the line stays out. In Pile-On it can use the slam's own signal.

**Orza and Bolus are thin**, and Bolus's five brawl lines are older than Orb's direction for him. On the rewrite sheet, Orb turned down all six lines where he reports on his own machinery and picked the one where he handles food. So "My sensors say you're packed with protein!" and "Titanium plating, snack!" are the first two I'd retire once new lines are picked. Orb ticked them, so they stay until Orb says. What Orb ticks on the second rewrite sheet joins here.

## What stays silent

Taunts, a swing on low health, a signature taken, the last stand, a finisher landed or survived, pulling apart, and the blow after a chain. Everything there comes from the sheet approved as a whole, so none of it has earned a place. Orza and Bolus also stay silent on the first blow and in a flurry, Orza when she misses, and Loupe in a flurry. Beam struggles (about two a match) and transformations (five or six) have no spoken moment in the code at all.

## How often a line may come back

| Setting | Today | Proposed | What it does |
| :--- | ---: | ---: | :--- |
| `line_cooldown_s` | 180 | **3600** | No line is said twice in a match |
| `per_fighter_gap_s` | 8 | **30** | A fighter rests half a minute between lines |
| `global_gap_s` | 3 | **10** | Nobody talks over the last line |
| `beat_cooldown_s` | 12 | **30** | The same moment rests half a minute |
| `chance`, perfect block | 0.8 | **0.2** | The busiest moment: about 25 a match (QA) |
| `chance`, first blow | 1.0 | **0.5** | One line each, so not every match |
| `chance`, missed | 0.25 | **0.5** | Only 4 or 5 a match, and Orb's own lines are here |
| `chance`, the other four | 0.45 to 0.8 | **half of today's** | |

**What that sounds like.** I played the set to two full six-minute computer duels, Grist against Loupe:

| Settings | Lines a match | Said twice | Usual quiet between lines |
| :--- | ---: | ---: | ---: |
| Every line, as the data is now | 29.5 | 1 | 10 s |
| This set, today's settings | 21 | **5** | 12 s |
| This set, no line twice | 16 | 0 | 14 s |
| **This set, no line twice, rests as above, every chance halved** | **10** | **0** | **38 s** |
| This set, longer rests still | 6.5 | 0 | 67 s |

I'd take the ten. It is about five a fighter, out of eleven to thirteen, so a line comes round roughly every two or three matches. **Two matches is a small sample**, and they ran with every chance halved, not with the block and miss numbers in the table above. I'll run twelve on the exact settings when the PC is free.

The game doesn't remember what was said in the last match, so the same line can still open two in a row. Fixing that needs code, and I wouldn't hold the set for it.

## Which lines rest and which may retry

- **Nothing is ever said late.** A line that is blocked by a rest is dropped. It was about that blow, and seconds later it is about nothing.
- **The first blow is the exception to the rest, not to the lateness.** Today, if another line played in the three seconds before, it is skipped and marked as used (QA: 6 of 30 matches). Let it speak through the rest, at the moment of the blow or not at all. A retry later would have Grist claim the first hit after the third.
- **The other moments** come round again by themselves.

## Pile-On's five moments

The lines are on `pile-on-lines.md`, for Orb to mark. **The game already sends a signal for every one of these**, so for the five moments the fight itself doesn't change. Only the line picker does. The shouts further down do need a new signal.

| Moment | What it reads | About how often | When a line may play |
| :--- | :--- | :--- | :--- |
| A wave is cleared | `horde_rest` | 5 times in a six-wave run | Three times in four. One fighter speaks, and it isn't the same one twice running |
| You hit the body your partner sent | The picker remembers each body's last `attacker` from its `horde_break` on. A hit by the other player (`horde_juggle`, `horde_bounce` or `horde_slam`) is a partner's hit. The landing's `horde_bounce` (text "land") has no attacker and is skipped (Encounter, `docs/director/answers-2026-12-21.md`) | Not counted yet: needs two players | At most once a wave each |
| A slam | `horde_slam` (`attacker`) | About 150 a run | At most once a wave each, and only when it ends a juggle both of you had a hand in |
| A long juggle | `horde_juggle`, whose `text` is the hit count, with both players' hits in it | Not counted yet | Once a wave at most. **Four returns between the two of you,** which is where `docs/design/co-op-setups.md` §5 asks for a line. Until that rally is in the game, the eighth hit is a stand-in guess: a body takes about four on average (707 sends, 172 bodies broken) |
| Your partner goes down | `horde_down` | Not counted yet | Always, but no line twice in a run |
| He gets back up | `horde_up` | Only when a wave is cleared, on the same tick as `horde_rest` | It takes the cleared wave's line, so one line plays and not two. Either man may speak. **Its lines are written and held** until Orb has marked the open sheets |

Counts are QA's, for one scripted player over 12 minutes (`docs/qa/runs/8f7bffde/pile-reads/`). **Knocking an attacker off your partner has no line yet**, because the game sends no signal for it. It would need one small new one, and nothing here waits for it. Online, a line waits until the hit is confirmed.

**No line is said twice in a run**, and the rests in the table above hold here too. With fifteen lines at most, a six-wave run should have about ten of them. That is an estimate; nothing has been played.

**The shouts on a pass** are separate: one to three words, six for each fighter, three for sending an enemy across and three for taking one. They work with any partner.

- **Only on a real pass:** the design's one test (`co-op-setups.md` §7), your partner sent the body and you can still get to it, once per change of hands. Never on an ordinary juggle hit.
- **One voice a pass.** The sender's call or the taker's claim, not both, and no claim if a full line plays on the same hit.
- **Each fighter rests 30 seconds between shouts,** and the same words rest two minutes. That caps it at two a minute each. First values, not played.
- Shouts may come back within a run. The full lines may not.

**Most of these lines are for Grist and Loupe together.** "You were supposed to lose to me." means nothing to Orza. Those lines carry the partner's name, and stay silent with anyone else. A line that needs no history carries none and plays with any partner. Grist needs the most of that kind: Orb hosts, the host starts as Grist, and Orb has stayed with him, so his lines are heard all evening. The second player very likely starts as Loupe: that is the roster's order, though nobody has confirmed it in the join menu.

### Who each line is said to

The caption says who a line is for (UI, 21 December): "Loupe to Grist: ..." on a shared screen, "Loupe to you: ..." when each player has their own. So every partner line carries a `to` field: `partner`, `enemy` or `nobody`. The last column is the "partner" field above: who has to be there for the line to make sense.

| # on the sheet | Line | `to` | Plays with |
| ---: | :--- | :--- | :--- |
| 1 | Grist: Want to fight me while we wait? | partner | any |
| 2 | Grist: I think I knew one of those guys! | partner | any |
| 3 | Loupe: I'm not counting. How many did you get? | partner | any |
| 4 | Loupe: Don't get tired. You're next. | partner | Grist only |
| 5 | Grist: What did you do to this one? | partner | any |
| 6 | Grist: Do that again, but harder! | partner | any |
| 7 | Loupe: Don't throw him at my face. | partner | any |
| 8 | Loupe: You could have just hit him yourself. | partner | any |
| 9 | Grist: Loupe would've dodged that! | enemy | Loupe only |
| 10 | Grist: You're tougher than you look! | enemy | any |
| 11 | Loupe: I was picturing you. | partner | Grist only |
| 12 | Grist: This is the best thing we've ever done! | partner | any |
| 13 | Loupe: If he lands, it's your fault. | partner | any |
| 14 | Grist: Which one of you did that? That was amazing! | enemy | any |
| 15 | Loupe: You were supposed to lose to me. | partner | Grist only |

**All twelve shouts are `partner`, and play with anyone.** Nothing is `nobody` yet.

**With subtitles off, only the words can say it.** Where a line is in doubt, the partner's name opens it. The one I'd call in doubt is 6: he says it as he hits an enemy, and "do that again" could be meant for the man he hit. If Orb keeps it, it opens with the name, which means one version for each partner. The wording waits for Orb's marks.

## What it takes to switch on: one change, after Orb has marked the Pile-On lines

| Owner | What they do |
| :--- | :--- |
| **Voice Lines (me)** | The final list: every liked line, its moment and its source. The lint learns the two new source names and the five new moments, with a cleared wave treated as a break |
| **Narrative** | The data edit in `live_barks.json`: the first set in, the eight silent moments out of `beats` (the schema refuses an empty list) with their lines noted in `excluded_lines`, the five new moments in with each line's `to` and partner, and the new rests and chances |
| **Tools** | The schema: two new `source` names (liked in a warm-up round; Orb's words from one), a "partner" field so a line can be kept for one pair, a `to` field on every partner line (`partner`, `enemy` or `nobody`), once-a-wave and hit-count limits on a moment, and the shouts as their own list with their own rests. And a way to have the lines on in Orb's copy and off on main: the data has one `enabled`, and I found no switch that reaches it |
| **UI** | In `ui/core/narrative_barks.gd`: the five new moments and the getting-up one, each body's last attacker, the partner rule, the once-a-wave limits, the shouts, a downward-only rule for a launch line, the caption's "to" words, and the first blow speaking through the three-second rest. In `ui/tools/bark_check.gd`: the two source names, and its rule of at least three lines in one minute, which this set will fail by design |
| **Encounter** | A signal for a real pass (your partner sent it and you can reach it), and the count of returns, when the co-op pass is built |
| **QA** | In the two-player runs it already holds: how often a body goes from one partner to the other, how long shared juggles get, and how often a partner goes down |
| **EP** | Which copy it goes in |

The one-on-one set alone would need no new picker code beyond the first-blow fix. The five Pile-On moments do.

## Why the two come on together

**In Pile-On the game speaks one line a match, the opening blow's.** Blows on the pack don't count as heavy, and a felled enemy isn't a launch, so no other moment fires. If Orb and Orb 2 play co-op Pile-On, they will hear almost nothing of this set, and Loupe's one line ("This is the fight you wanted, right?") is wrong to a crowd. So the set waits, and comes on together with the Pile-On moments above (EP, 21 December).

## After this: what to write next

By how often each moment happens (QA, 30 duels) and is heard now: **perfect block**, **launch**, **heavy blow taken**, **taunts** (4.9 a match, silent here), **low health**, **misses** (4.5). Then the two with no spoken moment yet: **beam struggle** (1.9) and **transformation** (5.6). **A signature taken** (heard about twice a match) and **last stands** (1.5) come after those. Finishers, pulling apart and the blow after a chain are each heard less than once a match and can wait.
