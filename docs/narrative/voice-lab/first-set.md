# The first small set: lines that have earned a place

Voice Lines Director, 2026-12-21, on the EP's brief. For Orb's copy, **after** Orb has marked the round 3 rewrites. A plan: no data file is changed. **AI disclosure:** the lines come from Orb, from Claude and from Google Gemini, as marked.

**A line is in only if** Orb wrote it, Orb ticked it one by one (the October brawl sheet), or Orb liked it in a warm-up round. A line is held back, even so, if it would say something untrue at its moment, or repeats an idea the same fighter already has.

## The set: 36 lines

*O: Orb's own words. B: ticked on the brawl sheet (B* was Claude's draft, the rest Gemini's). W: liked in a warm-up round.*

| Moment (its name in the data) | Grist (13) | Loupe (11) | Orza (6) | Bolus (6) |
| :--- | :--- | :--- | :--- | :--- |
| First blow (`first_blow`) | First hit's mine! Show me what you've got! *B\** | This is the fight you wanted, right? *O* | - | - |
| Lands a heavy blow (`heavy_landed`) | I didn't mean to hit you that hard... *O* | Still grinning? Get up and try again. *B\** | Hahaha! Look at you bleed—what a gorgeous mess! *B* | Gotcha! My sensors say you're packed with protein! *B* |
| Takes a heavy blow (`heavy_taken`) | You're really strong! *O* / Ooh, felt that in my back teeth! Nice shot! *B* | You're not holding back, are you? *O* / That's your heavy hitter? Strictly third-rate. *B* / Where was that a minute ago? *W* | Oh, you dirtied the silk? That'll cost you a limb. *B* / We're going to break that hand. *W* | Hey, that's the steel arm! Bite the meaty one! *B* |
| Perfect block (`guard_caught`) | Try not to rotate your shoulder like that... *O* / Whoa, that one had real weight behind it! *B\** / There it is! I've got your timing dialed in now! *W, Gemini* | I'm not impressed. *O* | All that grunting just to wrinkle our cape? Tragic! *B* | Titanium plating, snack! Though your knuckles look real crunchy... *B* |
| Misses (`missed`) | Hey, you're fast! *O* / Clean slip! You read my shoulder, didn't you? *B* | You're agile, I'll give you that. *O* / Quit hopping around like a flea and trade with me! *B* | - | sensor timing needs recalibrating... *O* / Quit dodging! I'm burning more calories than you're worth! *B* |
| Launches the other man (`launch_given`) | I want to see your new technique... *O* / Don't tell me that's enough to keep you down! *B* / I've been wanting to try that one on you! *W* | Are we here to play games? *O* / I barely touched you. *W* / Don't smile at me like that. *W* | Petition denied! Crawl back if your legs still work! *B* / Get up, we want to do that again! *W* | Gotta tenderize the tough ones! Don't crawl too far, lunch! *B* |
| Caught in a long flurry (`flurry_taken`) | Faster! I'm just starting to see your timing! *B* | - | - | - |

**Held back, though ticked:**
- Loupe, "Stay buried in the rubble where you belong!" It was written for a launch into a skyscraper. The game says it on any launch, over open sea too.
- Loupe, "You're holding back, aren't you? Hit harder!" It is nearly his "You're not holding back, are you?", and one match could play both.

**Orza and Bolus are thin**, and Bolus's five brawl lines are older than Orb's direction for him tonight. What Orb ticks on the rewrite sheet joins here. If Orb likes the new Bolus, I'd retire "snack" and "lunch" from this set first.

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

## What it takes to switch on

The picker (`ui/core/narrative_barks.gd`) needs **no new code** for the set itself. A fighter with no lines at a moment is simply quiet. It doesn't read `excluded_lines`; a line stops playing because it has left its moment's list. But four things around it do need a hand:

| What | Whose | Why |
| :--- | :--- | :--- |
| Take the eight silent moments out of `beats`, with their lines noted in `excluded_lines` | Narrative | The schema refuses a moment, or a fighter in one, with an empty list |
| Two new `source` names: lines liked in a warm-up round, and Orb's words from one | Tools (schema), UI (`bark_check.gd`), me (lint) | Both lists are closed, so the seven new lines would fail |
| `bark_check.gd` expects at least three lines in one minute | UI | At a line every half minute, it will fail by design |
| A way to have it on in Orb's copy and off on main | Tools | The data has one `enabled`, and I found no switch that reaches it |

And the first-blow fix above, which is UI's.

## The one thing to know before switching it on

**In Pile-On the game speaks one line a match, the opening blow's.** Blows on the pack don't count as heavy, and a felled enemy isn't a launch, so no other moment fires. If Orb and Orb 2 play co-op Pile-On, they will hear almost nothing of this set, and Loupe's one line ("This is the fight you wanted, right?") is wrong to a crowd. The set is for one-on-one matches until Pile-On has moments of its own.

## After this: what to write next

By how often each moment happens (QA, 30 duels) and is heard now: **perfect block**, **launch**, **heavy blow taken**, **taunts** (4.9 a match, silent here), **low health**, **misses** (4.5). Then the two with no spoken moment yet: **beam struggle** (1.9) and **transformation** (5.6). **A signature taken** (heard about twice a match) and **last stands** (1.5) come after those. Finishers, pulling apart and the blow after a chain are each heard less than once a match and can wait.
