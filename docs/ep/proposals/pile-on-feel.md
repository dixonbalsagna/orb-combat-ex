# Pile-On: how it should feel

**From Orb's stand-in, 10 December 2026, for the EP, then Camera, UI and Encounter.** Made with AI assistance. This is my best estimate of what Orb wants after playing Pile-On alone tonight. It isn't Orb's word except where it quotes them. Every number is a first value for its owner to measure and move. Nothing here is built.

**What Orb said:** the mode "feels great", above all knocking weak enemies into buildings and craters with heavies. "A lot of tuning will be necessary." The camera is "absolutely untenable": it "rapidly" changes "tracking priority across all the fighters", the screen shifts erratically, and it could make people motion sick. Orb wants "serious overhauls made to the camera system to accommodate multi-fighting", a thin picture-in-picture strip at the edge for knockbacks and voice lines, the little globe map with its red trail kept for good, weak enemies "a little tougher", and the frame drops on the old PC looked at.

**The order I'd hold:** the camera first, because a mode that makes people queasy can't be tuned. Then the frame drops. Then tougher enemies, the globe map, and the strip last.

## 1. A calm camera for many enemies

### What I think went wrong

Today the picture tries to hold every enemy that is winding up, open or reeling near you. With three enemies cycling through those states several times a second, who counts changes several times a second, and the picture follows. The build Orb played had the kept target and its camera framing switched off, so the target jumped as well, and the swinging ring tilts toward whoever the target is, so the world turned with it.

### The rule

**The picture belongs to the player.** It holds two things: your fighter, and the one enemy you are fighting. Everyone else is seen when they happen to fit and is never chased.

| | |
| :--- | :--- |
| **Your fighter** | Always on screen, and held steady: it stays in the middle of the picture and does not slide about because of what enemies do |
| **Your target** | The enemy you chose, or the one the game chose when you had none. Held in the picture while within reach of a flight. This needs the kept target switched on: a target that jumps is a camera that jumps |
| **Every other enemy** | In the picture if they fit at the size the first two set. They never pull it wider, never move its centre, and are never followed out of it |
| **Your partner** | The two-player rules as they are: one picture while you are close, a split when you are far. Enemies never open, close or move the split |

### What earns a change of who is framed

| Earns it | Does not |
| :--- | :--- |
| You pick a target (a flick at someone; the D-pad when it lands) | An enemy arriving |
| Your target is knocked out and the next one is taken. The picture waits about half a second first, so the knock-out is seen, then eases across | An enemy winding up, swinging, reeling or falling |
| An enemy outside the picture winds up at you. The picture eases out just far enough to show it. Better still, enemies only wind up where you can already see them, and the picture never has to move | The nearest enemy changing |
| You are launched, or you launch your target with a full heavy (the launch shots as they are) | A weak enemy being sent flying. That is the strip's job (section 2) |

### In numbers Camera can test

Measured over three minutes of Pile-On at wave 3 or 4, one player, on recorded input.

| # | Measure | Pass |
| :-- | :--- | :--- |
| 1 | Changes of who is framed that the player did not cause | At most 6 a minute, and never two inside 2 seconds |
| 2 | Changes the player did cause (picking a target) | Always allowed, always eased. Start to settle takes at least 0.4 seconds |
| 3 | **Where your fighter sits on the screen** | It moves no more than a quarter of the screen's width in any one second, except in a launch. I think this is the number that says "erratic" |
| 4 | Your fighter inside the middle 70% of the width and 75% of the height | 98% of the time, and never off screen |
| 5 | The picture's sideways drift changing direction, when you did not turn round | At most 4 times in any 10 seconds |
| 6 | Zoom: the size your fighter is drawn | Changes at most a fifth in any second, and reverses at most twice in 10 seconds, outside a launch |
| 7 | Your target in the picture while within 30 body heights | 95% of the time |
| 8 | The swinging ring tilting because the target changed | Starts no sooner than 0.3 seconds after the change, at most once every 3 seconds, and never above the turning speed Accessibility already caps |
| 9 | Cuts | None in Pile-On between the first bell and the result |
| 10 | A wind-up at you that begins outside your picture | None (the trial's own row) |
| 11 | The horizon | Level. The picture never rolls |

### What Orb hasn't asked for, and I would

- **A still zone.** While your fighter stays inside a box in the middle of the screen, the picture does not move at all. Small moves in a brawl then cost no camera motion. I think this does more for the queasy feeling than any cap.
- **Look where you are going.** When you fly at speed, the picture leads a little in the direction you fly, eased, so the enemy you are flying at comes into view before you arrive.
- **One player setting, "Camera motion: Steady, Standard, Lively".** Steady is the rules above at their tightest and is what Reduce motion picks. Players differ a lot here, and a setting is cheaper than an argument.
- **No arrows over anyone.** If an enemy off the screen is about to hit you, the sound says so first. A small tick at the screen's edge is the most I'd accept, one at a time, and Orb should see it before it ships.

## 2. The cut-in strip

Orb: "a thin, wide strip-shaped cut-in PiP at the edge of the screen when a knockback happens, or a voice line occurs". Low priority. Orb asks how early in the alpha it could land.

**Why it matters more than it looks:** it is what lets the main picture stay calm. The best moment in the mode is an enemy flying into a building, and the main picture must not chase it. The strip chases it.

| | |
| :--- | :--- |
| **What opens it** | (1) A blow of yours that sends an enemy out of your picture, or into a building, a crater or the sea. (2) A line spoken by a fighter who is not in your picture: your partner far away, or a named fighter arriving. Nothing else. Not an arrival, not an enemy's blow on you, not anything already big in the main picture |
| **What it shows** | The live game through a second, steady camera on the flying enemy, wide enough to see what they are about to hit. It ends on the crash. For a line, the speaker, live. No drawn portrait, no words, no decoration |
| **Where** | Along the top edge of your own picture, under the name plates, on the side the enemy flew. If your fighter or your target is up there, the bottom edge. Never over a fighter, a plate or the globe map |
| **How big** | Thin and wide: about 45% of the picture's width and 12% of its height. The strip the game has today for big one-on-one hits is 56% by 20% and slanted; this one is thinner and straight, and hugs the edge |
| **How it comes and goes** | It slides in from the edge in about a tenth of a second and slides out the same way. No fade and no wipe across the picture |
| **How long** | A knockback: until half a second after the crash, at least 0.9 seconds and at most 2.5. A line: as long as the line, at most 3 seconds |
| **How often** | One at a time. No sooner than 6 seconds after the last one, and at most 6 a minute. In a busy wave most knockbacks get none: the strip picks the heaviest blow and the best crash. A bigger moment may replace a smaller one that has been up half a second |
| **With the split screen** | It lives inside one player's picture and never crosses the line between the two. It never changes the split, and the strip and the split never change in the same second. No strip in a picture narrower than 40% of the screen |
| **Settings** | One row, which the game already has for its strips: live, a still picture, or off |

**How early could it land?** My read is early, because most of it exists. The game already draws a strip with a second live view for big one-on-one hits, and Camera built a "damage inset" in October that points that view at a building; it is switched off and parked. What is new is the thin shape, these triggers and the ration. Camera's plan should give Orb a date. I would not build it before the main picture passes section 1.

**For the EP, not for Orb's page:** the existing strips become a still picture under Reduce flashing, which is the default. So by default this strip would be a still. A calm live version for the default needs VFX and Camera to agree one, and Orb's taste applies to it. The strip also costs a second drawing of the world, so it has to be off wherever the frame rate is already short.

## 3. The globe map

Orb: the little globe from the October flight prototype, "with the trail showing the path around the planet", in the game for good, with a toggle and sizes, for players as well as dev builds.

| | |
| :--- | :--- |
| **What it draws** | The planet's own land in quiet colours. Your flight for the whole match as a red line. You as a bright dot, your partner as a diamond. Cities as faint specks. Nothing else: no enemies, labels, numbers or arrows |
| **The swinging ring, drawn** | A faint loop round the globe: the ring you are on. When the ring swings, you see the loop tilt. This is the one place in the game where the swinging ring can be seen whole, and I think it will teach it better than any words |
| **How it moves** | It turns, eased, to keep you on the near side. It never jumps |
| **The trail** | Red, as Orb said. The newest lap is full width and older laps are thinner, so eight laps do not become a red ball. It is a line, so it reads without the colour too |
| **Where** | UI's choice from the two that are clear of fighters and plates: bottom centre (UI's October page) or top left (where the prototype had it) |
| **Sizes** | One row: **Planet map: Off, Small, Medium, Large.** Small is about a seventh of the screen's height (UI's October size), Medium a fifth, Large a quarter. UI's October page set an area limit that kept the turning globe harmless at Small; Medium and Large must be checked against it, and turn more slowly if they need to |
| **Two players** | One globe in each picture when split, one when together, each with its own row |
| **After the match** | The whole trail, large, on the match-over screen |
| **Dev builds** | The same map. Extra readouts (laps, the seed) only in dev builds |

It should be the same globe as the campaign screen's map, small here and large there, so a player learns one map.

## 4. "A little tougher"

Today the weakest enemy falls to one light tap. I think that is what reads as too weak: there is no one-two, only a pop.

| Enemy | Today | A little tougher |
| :--- | :--- | :--- |
| **The weakest** | One light, or anything heavier | **Two lights**, or one medium, or one heavy |
| **The big slow one** | Four lights, two mediums, or one heavy | Six lights, three mediums, **still one heavy** |
| **The fast one** | The same as the big one | Unchanged. Catching it is the work |

**The rule under the numbers: tougher against taps, never against the heavy.** A heavy sends any weak enemy flying in one blow, today and after. That is the thing Orb loved, and nothing here taxes it.

- **The first hit has to show.** A weak enemy that survives a light reels for a moment, so the second blow feels like a finish and not like hitting a sponge.
- **A wall finishes anyone.** A weak enemy knocked into a building, a crater's rim or the ground hard enough goes down whatever they had left.
- **Tougher, not longer.** Twice the taps on the weakest enemy would stretch a run. I would cut the number of the weakest in each wave by about a quarter and keep the run's length where it is. Fewer bodies also helps the frame rate and the camera.
- **With two players** the pack is already half again as tough. I would hold the weakest at two lights there too, so the one-two is the same alone and together.
- **An idea, not a first value:** a thrown enemy who hits another enemy staggers them both. It needs Game Design and Orb before anyone builds it.

## 5. The frame drops

Orb saw frames drop on the old PC "while several enemies chase and the path changes", which is when the swinging ring is tilting. Performance has that next. From Orb's chair: it outranks the strip, and the strip must never make it worse.

## 6. What to ask Orb after the next play

1. Did the picture ever move when you had not moved and had not picked someone?
2. Did you always know which enemy you were fighting?
3. When you sent one flying, did you see where they landed, or want to?
4. Do the weakest enemies now feel like a one-two, or like a chore?
