# The ring at any angle: what a swing does in play

Owner: Game Design, by the EP's brief. Rulings for the turntable, 2026-10-31; nothing is built or measured by me. Every number is a first value, and the arithmetic is mine for World and Camera to check. Orb's words: "the angle the fighters fight along the surface of the planet should be ready to dynamically adjust and change determined by the fight choreographer and any other necessary game system", with the fighters "always on the same relative band". After trying the prototype: "the turntable approach in E and E2 seems to be closest to my vision." So **the world visibly swings round the fighters.**

**This replaces my page of 2026-10-30,** which ruled a large step hidden at a launch and asked whether a visible swing was Orb's picture. It is. What stays from it: a launch is the best moment, every big move should arrive at something, and a player steers through the fight, never by a control. *(Amended 2026-12-14 for Pile-On: Orb couldn't turn their path, so with nobody in reach the right stick turns it, `docs/design/rulings-2026-12-14.md` section 2.)*

## The rules in short

1. **A swing changes what the fight is in front of, and nothing in the fight.** Fighters, gaps, velocities and the stick all work along the line exactly as they do now. The world turns behind them.
2. **It never refuses, it slows.** A swing's rate falls with the gap, so no gap needs a limit: `rate = min(rate for its cause, sweep limit / distance from the pivot)`.
3. **The pivot is the fighter on the ground.** Only a standing fighter can feel the ground move, so he's the one kept still.
4. **It runs in a launch, a chase, a form's pause and, slowly, a brawl. It stops for a beam, and for a throw along the ground (§17).**

## 1. The six hard tests, against a visible swing

| # | The test (2026-10-30) | Now | Why |
| :--- | :--- | :--- | :--- |
| 1 | The rival stays on the same side of the screen | **Kept** | It needs no effort: the order along the line is untouched at any angle. A swing past 180° doesn't flip anyone |
| 2 | Everything in reach unchanged | **Amended: the rival and his reach are exact. The ground moves, at a walking pace at most, and a face never arrives.** | Written for an instant step, where the ground would jump. A swing can't keep the ground the same, because a turn is new ground, but it can make it slow. In numbers: a standing fighter's ground moves at most 75 units a second (1 bh a second, §3), and a swing eases to rest before a building's face reaches him |
| 3 | Attacks close as before | **Kept** | The gap is along the line, and a swing doesn't touch it. Pillar 3 holds with no new rule |
| 4 | A visible cause; never in a brawl | **Split. "A visible cause" is withdrawn, and "never in a brawl" becomes "slowly in a brawl".** | A swing is its own visible cause. The reason for the brawl ban was surroundings jumping under a pressing player, and a swing doesn't jump. What's left is distraction, which is a matter of rate (§2). **Kept from it: a swing never starts from a press, so it can't be used as a dodge** |
| 5 | No marker, dissolve or fade; instant change justified | **Kept, and tightened: no instant change at all.** A swing eases in and out, per Orb's rule on the camera | The whole point is that it's seen |
| 6 | The world remembers | **Kept, and it's now on screen.** The crater he just dug has to swing away with the ground, and a tower has to keep its damage as it goes | A mark that changes in view is a bug the player sees at once |
| 7 | **New: the world turns as a solid thing** | **Added** | The prototype re-lays the ground from a field each tick, and its pop figure is large (356 units on E, 115 on E2). Ground that morphs instead of rotating fails this, whatever the numbers. The look gate decides, and Rendering and World own it |

## 2. What fires it, how fast, how far, how often

Rates are at the peak, on Camera's ramps (§9). The prototype's 30°/s is a starting number; a launch needs more.

| Moment | Runs? | Fires on | Peak rate | How far | How often in a 6 to 8 minute match |
| :--- | :--- | :--- | ---: | :--- | ---: |
| **A launch** | **Yes, the main use** | The kick, once the hit-stop ends, when the planner's arrival is off to one side. **It rests at least 0.35 s before contact** (Camera's `LAND_HOLD`), so he meets a still world and the planner's aim holds | **60°/s (§9)** | Up to 180°, as far as his flight has time for: about 60° per second of flight less 15° (Camera), so 45° in a 1 s launch and 90° in about 1.75 s | 2 to 5 |
| **A chase, a flee, a zip away** (a player flying flat out by choice gets only §13's nudge) | **Yes** | The chase's or the flee's start. The hero leads toward interesting empty ground, the villain hunts toward towns. Later small corrections are fine, as both are in the air | 45°/s | Any | 1 to 3 |
| **A form's pause** | **Yes, as it ends** | The first live tick after the pause (§11's addendum). The pause itself turns nothing | 30°/s | Up to 90° | 1 to 3 |
| **A brawl, a rally, a knock-back** | **Yes, slowly** | Nothing else has fired for about 45 s and something worth seeing lies within 60°. A swing running when a chase catches up eases down to this rate rather than stopping. **It eases to rest rather than bring tall land round in front (§9)** | **10°/s** | Up to 60° | 2 to 4 |
| **A beam** | **No** | A swing eases to rest in the beam's tell (about 33 ticks, so the ease fits) and stays there until the beam is gone. Otherwise the groove curves, the blast misses what the plan aimed at, and the damage inset can't credit it. Shots and mines are unaffected | 0 | | |
| **A throw along the ground** | **No** | From the release until the thrown body has stopped (§17). A groove again: the trench has to lie where the body went | 0 | | |
| **A beam struggle** | **Not at first** | It's an obvious set piece for a slow orbit, for Orb's look later. The rooted pair may stand far apart, so it would hardly turn anyway | 0 | | |
| **The hit-stop, a finisher, a KO, the intro, a grab's set piece** | **No** | Frozen in a hit-stop (live ticks only), and the camera owns the others | 0 | | |

- **How often, in total: 6 to 12 swings a match, about 3 to 8% of fight time (§11's addendum).** This comes from a score that falls with how recent the last swing was, not a cap, and Orb's "bigger or more often" after seeing it moves the score. **If Performance's budget can't carry that, the order to cut is brawls first, then form pauses, then chases.** A launch's swing is the last to go.
- **Every launch or chase swing arrives at something:** the planner scores the arrival. A brawl's swing brings something into view. A swing to nothing isn't taken.
- **The ceiling is 98°/s at the worst screen shape, 65°/s under Reduce flashing (§9).**
- **Reduced motion:** a setup flag, closed in §9.
- **Long trips are its best home.** A swing during a long flight is also the cheapest answer I have to Orb's "experience of speed and power": the far land wheeling past as he crosses it.

**The pivot.** A standing fighter if exactly one is standing: his ground sweeps nothing. The midpoint if both or neither are. A change of pivot leaves everything where it is and only changes how it moves next, so it eases over 20 ticks and never pops. **A swing with an arrival keeps its pivot on one planet point until it rests (§8).**

## 3. A far fighter's ground

A fighter at distance `r` from the pivot sees ground move at `r × rate` (over a whole turn, the chord `s sin(θ/2)` for a pair turning about their midpoint). **So I replace a limit on the angle with a limit on that speed:**

| | Sweep limit | Why |
| :--- | ---: | :--- |
| **Standing:** on the ground, on the water's floor, down, buried, skidding | **75 units a second (1 bh a second)** | About what a fighter's feet can hide. Faster reads as him skating sideways |
| **Airborne** | **6,000 units a second (80 bh a second)** | About launch speed: he already crosses ground this fast, so the world adds no new speed to the picture |

**So what gap allows a swing? Any. It just slows:**

| Both standing, gap | Fastest rate | | One standing, gap to the other | Fastest rate |
| ---: | ---: | | ---: | ---: |
| 150 | 57°/s | | up to 5,700 | 60°/s |
| 300 | 29°/s | | 15,000 | 23°/s |
| 1,000 | 8.6°/s | | 30,000 | 11°/s |
| 3,000 | 2.9°/s | | | |
| 6,000 | 1.4°/s | | | |

- **Under 2°/s it holds still,** since it wouldn't read as a swing: two standing fighters over about 4,300 apart. That's a held swing rather than a refused one, and it carries on once one takes off. It's also why a launch's swing has to finish before he lands.
- **This withdraws the 300 and 450-unit ground rules:** those limited a jump, and nothing jumps now.
- **Ground that rises under a standing fighter** is handled by the rule for a waded body (`rulings-2026-10-30.md` row 9): at most 7.5 units a tick, and he keeps the stick. At 75 units a second of sweep, that only bites on a cliff.
- **A building's face and a standing fighter, or a locked pair in the air (§8):** the swing eases to rest 0.5 bh short (`depth.md` §2's clearance). The director should pick a bearing that avoids it, and this is the backstop.
- **A building's face and an airborne fighter who isn't in an exchange:** it passes through him with no damage and no stop, shown with the existing see-through. **A sweep is never a contact, and only his own flight makes one.** At up to 6,000 units a second it would otherwise be a free slam from nobody's blow. QA counts these, because that's what would make this look wrong.

## 4. A held stick

**It means exactly what it meant.** Stick right is screen right, along the line. **The rival stays on the same side of the screen,** always. A swing adds no velocity, no push and no drift, and his velocity along the line is untouched, so holding right through a swing carries him along a curve on the planet without his doing anything or feeling a tug. Altitude, the right stick and every aim read as before. **No control steers a swing:** the stick's kind still wins for a launch (`stickWins`), and where he drags or flees a fight still leans it. *(Amended 2026-12-14: in Pile-On, with nobody in reach, the right stick held up or down turns the ring at 30° a second, `docs/design/rulings-2026-12-14.md` section 2. A one-on-one is unchanged.)*

## 5. The relative band, and the depth ruling

**Option A stands** (`rulings-2026-10-30f.md` row 9), and **it should land before any of this.** With depth off, a fighter eases back to the plane after every flight at 20 units a tick, eased in and out, so 60 ticks for the largest gap of 1,200 and 15 for 300. Burials, holds and set pieces delay it. No snap: an attacker's close takes him to an off-plane target's depth. He passes through a face with no damage, with the existing see-through. QA's row: gaps over 30 under 0.5% of strikes, the largest at most 75, no standing face in the gap as a hard test, eases through faces reported.

**The relative band under a swing:** the line through the pair is the band's centre, and the band turns with it. A fighter's depth is relative to that line, so a swing never changes it, and the ease in row 9 runs through a swing unchanged.

**What a swing later makes unnecessary.** The hits came from building-aimed flights moving a fighter 1,200 in depth. A swing can bring the building onto the line instead, with no depth move at all. Encounter should plan to retire those depth moves once swings are on. Option A stays as the safety net, and it's needed now.

## 6. Pillars, and what I withdraw

**Pillar 1, the planet is the arena:** truer. It's now visibly a planet. Flying on returns you to where you started only if nothing swung in between, and I accept that. **Pillar 3, never out of range:** untouched, because the gap is along the line and the pair are always on one line. It must never become a dodge, hence test 4.

| `rulings-2026-10-19b.md` | Now |
| :--- | :--- |
| 1a, calm ticks only, never in a brawl, under a hard cut | **Withdrawn,** for swings. No cut at all. Never under a dissolve or wipe stays |
| 1b, at most 10°, 4 a fight, 60 s apart, 40° of drift | **Withdrawn:** the falling score and §3's sweep limit replace them |
| 1c, leans the way the fight was pushed; no button | **Kept** |
| 1d, off until built and played | **Kept** |
| 1e, the hero may bring a city into view | **Overturned:** a swing decides where the fight goes, so his care counts in full |
| 1f, 1h, the ground rules | **Withdrawn** (§3) |
| 2d, prefers the opponent's ground | **Kept** |
| 3d, a launch carries at most a sixth of the loop | **Kept** |

**Still bounded by bands that exist:** civilians lost at the KO 12 to 30%, and structures levelled by tier. No reward for reaching people. **Legal still owes a read,** because the choreographer takes a fight toward people on purpose.

## 7. What this rests on

- **The cost.** Research has the turntable an order of magnitude dearer than the ribbon, and over budget on the laptop while turning (E2's p99 is 46 ms against a 50 ms frame limit and a 0.2 ms read budget; E is 270 ms). My share of fight time (3 to 8% by §11's addendum, 10 to 15% when this was written) assumes that gets solved. **If it can't, launches only, at about 12 s a match, is the smallest version that's still Orb's picture.**
- **Places by plan.** A swing through a town needs buildings that stay themselves at any angle. Until then swings are honest only over open ground, and buildings are the thing Orb likes most.
- **Netcode's lead.** Research's 20-tick lead makes a bend final before it's laid, and a launch's stop is only 12 to 16 ticks, so a swing's ask may have to come a few ticks before the blow lands. Netcode's to say.
- **Nobody has seen real fighters in a swing.** The prototype has bars in scripted fights.

**For Orb, one question, once a swing can be seen with real fighters:** should the world swing while you're fighting up close, or only when the fight is flying? It decides the most cost: a pressing player's brawls are about half of fight time. My first value is slowly, at 10°/s, and it's the first thing I'd cut.

## 8. Addendum: Encounter's questions (`encounter.md`), 2026-10-31

**The largest finding: once the line tilts, walls have to be real.** No code stops a body at a building with depth off, which is safe only because World builds nothing on the plane. A tilted line reaches a block within 187 to 1,080 units, and Encounter's rough estimate is 10 to 26 strikes a match with a wall in the way, against 0 now. Orb has already objected to exactly that picture, and a villain hunting towns makes it worse on purpose. **So the rules I wrote for depth (`depth.md` §2 and §4) apply on any swung line, with depth on or off, in this order:**

1. **Rest on a street where there's a street** (question 3), so that most of the time the plane is clear again.
2. **What's left meets a wall as a wall.** Drift stops and slides (question 4). A flight makes contact, which is Encounter's `_checkHitSwept` on a swung line, and the planner reads it through the chain limits by tier.
3. **An attack with a wall between still closes,** in its own time and never misses (`depth.md` §4). It ploughs through where the launch ladder says that fighter's power can, and otherwise goes over the top. A blow lands with both on the same side.
4. **"No standing face in the gap" stays a hard test** for every blow, and QA's row now reads with swings on.

This costs collateral, which the existing bands bound, and a real collision path with depth off, which is L3's work in scratch. It also gives the fight what Orb asked for from the streets: a brawl that has to work with the buildings it's among. **The fallback, if that cost can't be met at first:** inside a place, a swing must rest on a street's bearing, as a hard rule rather than a score, which keeps the wall count near 0 but limits how a city can be approached.

| # | The question | The ruling | Owner |
| :--- | :--- | :--- | :--- |
| 1 | **Should an arrival's pivot stay on its planet point until the swing rests?** | **Yes,** for any swing with an arrival, whoever leaves that point. The arithmetic is decisive: 718 to 3,708 units off at 6,000 can't be corrected once the force is spent, and "the swing arrives at something" is the rule the page rests on. The point starts where §2 says: the standing fighter's feet, or the midpoint. **The sweep limits still win.** If someone standing ends up far from the pivot, the rate falls, the arrival is late, and he lands somewhere ordinary. Nothing pops to save an aim. A swing with no arrival keeps §2's easing pivot. Whether a launcher chasing away from a fixed pivot looks right is for the look gate | Encounter, World |
| 2 | **Row 9's hard test against §3's pass-through, in an aired brawl** | **Encounter's fix: a locked pair counts as standing, for faces only.** Locked means they're exchanging blows: a brawl, a rally or a grab. The swing eases to rest 0.5 bh short of them. The sweep limit stays by whether they're on the ground, which at a brawl's radius makes little difference. The pass-through in §3 is now only for a body not in an exchange: a launched fighter, or a chaser who hasn't closed | Encounter, World |
| 3 | **A street-alignment score inside places** | **Yes, and weighted to usually win inside a place.** It's the cheapest way to keep the plane clear, and a city approached along its own streets looks directed. It applies only inside a place, and it's a score, so a great arrival can still beat it. It needs World's street query | Encounter, World |
| 4 | **Brawl drift into a wall** | **It stops, as `depth.md` §2 already says:** the part of the motion running into the face stops, the rest slides on, and in a corner the pair go up and over. It does no damage, and gives no bonus or pin. Passing through is what Orb objected to | Encounter, Simulation |
| 5 | **Is distance from the pivot along the line, or in three axes?** | **On the ground plan: along the line and in depth, never altitude.** The turn is about a vertical axis, so height changes nothing about how fast the ground moves under him. With Option A landed, depth is near 0 and this is nearly the same as along the line. Option A remains first: a fighter left 1,200 off the line is exactly the 3.6°/s case Encounter found | World |

## 9. Addendum: Camera's section (`camera.md`), 2026-10-31

| # | The conflict | The ruling | Owner |
| :--- | :--- | :--- | :--- |
| 1 | **Rate** (re-ruled with the EP's call: Camera checked the lens and withdrew 150, `camera.md` §5) | **Builds use 60°/s for a launch. The ceiling is 98°/s, the worst screen shape (4:3) inside 0.045 of the width at the screen's edge. Over 65°/s needs a Reduce flashing answer, because the rate is the sim's and shared, and 65 is the worst shape inside 0.03.** Orb's slider and the flash reading may move it. `travel_budget` ships off, so these are a yardstick and the analyser is the real test. My earlier 100°/s used too wide a lens for Reduce flashing, and is withdrawn. Others stay at my rates. **Adopted from Camera:** ramps of 20 ticks in, so the whip stays clean, and 10 out; dead still through the hit-stop; rest at least 0.35 s before contact. **"A swing can't outlast its flight" stands,** and at 60°/s it matters: about 60° per second of flight less 15°, so a 1-second launch gets about 45° and 90° needs about 1.75 s of flight (about 10,700 units at launch speed). **So big swings belong to long flights,** and QA should read the long-journey row (at most 20%) with swings on. **The airborne sweep limit goes back to 6,000 units a second (§3).** At 60°/s it holds the full rate out to 5,700 units, which covers about the first 45°. Past that the rate falls as he gets further out, so by my arithmetic 90° takes about 2 s rather than 1.75. If Orb's slider moves the rate up, this comes back with it | Encounter, World, Camera, Research |
| 2 | **Both grounded in a split; strips and insets; a 6 s gap** | **Both grounded in a split: adopted, as no swing.** My sweep limit nearly gives this anyway, and a plain rule is easier to read. **It doesn't touch brawls,** which are close and in one pane, so a brawl's 10°/s stands. **Strips and insets: one at a time, but the swing wins and it isn't the sim's rule.** The sim must not read the camera, so a swing can't wait for a strip. Instead the camera closes a strip or inset with its usual wipe when a swing starts, and opens neither during one. The inset's rate has to be read again with this. **The 6 s: a score, not a cap, as Camera itself asks.** The recency term is set so that within about 6 s only a launch with a strong arrival can beat "stay", and a brawl's swing never can, since it still wants 45 s of quiet. QA reads the gap between swings. It's a band, not a rule | Camera, Encounter, QA |
| 3 | **Reduced motion** | **Closed.** A setup flag, `swingReduced`, yes or no. On, every peak is capped at 30°/s, the number in data, which replaces my "half the rates": a half of a rate that's still moving is no promise. So launches swing less, and some arrivals won't fit. **Online:** each player's setting crosses in the lobby before the match key is made, and it's on if either has it on. It's fixed for the match and read fresh at `newMatch` (Netcode's conditions). **Disclosure:** the other player sees slower swings and isn't told why or who, and I don't count that as disclosing anything. Orb can overrule. **Spectators and replays play at the recorded rate, so they need a render-side answer,** and this flag can't provide one. Camera's near-cut at the whip (a cut on action) is the candidate, opt-in for that viewer, if the field can show the end bearing early. **Owner Rendering and Camera, due before a replay viewer or spectator mode ships.** **Since then (Camera §5, Legal's RL-213):** a view-side cut or still, per shot, is the first answer for players too, because it never touches the sim or the other player. **So `swingReduced` becomes the backstop,** for where shown and sim ground would part under a standing fighter. How far they may part is Rendering's and Simulation's to say, and Accessibility reviews both | Netcode, Rendering, Camera |
| 4 | **Weigh destinations behind the fighter plane higher?** | **Yes.** It's what lets a player see it coming, and Camera's "it arrives" depends on it. A place on the near side arrives late from the frame's edge. It's one score term, smaller than the story terms, so a rival's home on the near side can still win | Encounter |

**One thing §8 and Camera must settle together.** Camera wants nothing standing in front of the fighter plane, and §8 makes walls real on a tilted line. So a building that stops a fighter must be drawn where it stops him, even if part of it stands in front of the plane, or he'd be stopped by nothing. Camera and Rendering should treat this as part of clip 3.

**From Rendering (`rendering.md` §5), 2026-10-31.**

- **With depth on, may a passing tower hide a fighter for up to about 8 ticks? Yes, with limits.** It reads as him passing behind something at speed, which helps the speed, and it's 0.13 s. **The limits:** only for an airborne fighter not in an exchange, since §8 rests a swing short of a locked pair; **no more than 8 ticks in a row and about 20 in any second,** so a row of towers can't strobe him or hide him for long, with the sweep term in the swing's score steering away from that. Rendering's area budget isn't raised for this, as that's a flash risk. **Orb sees it in Camera's clip 3 and can overturn it,** having already objected to fighters being partly hidden in the lobby. With depth off, the default today, the question doesn't arise, because the hole has no easing.
- **The flash lever: accepted,** used only if a city clip fails, and no number until there's a reading. It joins the rate law as one more term: `rate = min(cause's rate, sweep limit / distance, place's rate)`. **How it works:** data gives a peak rate by how tall the place is, read within Camera's bound of the pivot, so it depends on the gap and the planet and never on the camera. It eases in and out like everything else, and it's shared, so it applies to every player and every flash mode. **Reduced is the mode that counts,** being RL-208's take-down trigger, and Legal sees the first readings. **The price is that a swing into a city carries less angle,** in the place Orb most likes to see, so it's the last resort after Rendering's own levers, and if it has to bite hard that goes to Orb.

**Camera's remaining asks (`camera.md` §5), 2026-10-31.**

- **A brawl's swing eases to rest rather than bring tall land round in front: yes, as a state rule, not a score.** A slow swing is the worst case for it (at 10°/s, land 1,000 units out moves slowly enough to watch it sink), and a brawl has no need of it. "Tall land" is Camera's fixed test, so the sim never reads the camera: land above about 1,500 units, on the side turning forward, within 4,400 units of the pivot. For other swings it stays Camera's falling score for Encounter, by height only.
- **The horizon during a swing in a flat-out flight: the horizon gives way, and only as far as it must.** The swing is the sim's and shared, and the horizon is render-only, so it's the one that can differ by screen and flash mode. **The horizon turns at `min(v / R, that screen's ceiling less the swing)`,** eased, and comes back eased when the swing rests. So at 60°/s on a Half ring (47°/s), it keeps about 38°/s at 4:3 and all of it at 16:9, and under Reduce flashing it's nearly off at 4:3, with 5°/s left. On a full ring (23°/s) it keeps all of it outside Reduce flashing. I'm not taking Camera's simpler "ease it off during a swing" because the moving horizon is the read of crossing a planet, which is Orb's goal, and most of it fits.

## 10. Rate and size together, and small fast swings (2026-10-31)

Orb, after playing proto v2: "comfortable at every speed up to 240", "a little too extreme when paired with the maximum swing angle size", and "a swing speed of 240 could routinely be used for minimal swing adjustments without any disorientation". They also flew laps for fun on small, gentle swings.

**How far this evidence goes.** One player, on bars and boxes, with no fighters to track. It's evidence that the idea is comfortable, not a safety clearance, and **the flash reading still governs. Builds stay at 60°/s until that reading,** for every class below.

**What I withdraw.** My first page ruled out small frequent swings for cost, but with the resident map a swing reads nothing (`RESULT.md`), so that reason has gone.

### The law

`peak = min(the cause's rate, size ceiling(θ), sweep limit / distance, a place's rate, the flash governor)`

**The size ceiling:** `240 × min(1, sqrt(15 / θ))`, so one rate and one size in data, `smallRate` 240 and `smallSize` 15°. **The shape is a first guess fitted to two points:** fine at small sizes at 240, too much at 180° at 240. I've drawn it cautiously between them, since Orb had no fighters to watch. It does meet Camera's yardstick at 90°.

| Size | Ceiling | Time at the ceiling | Time in builds (60°/s) |
| ---: | ---: | ---: | ---: |
| 5° | 240, reaching 112 with a blow and 47 without, inside the floors | 8 or 12 ticks | 0.25 s with a blow, 12 ticks without |
| 15° | 240 with a blow, 141 without | 11 or 12 ticks | 0.75 s with a blow, 0.47 s without |
| 30° | 170°/s | 0.43 s | 0.75 s |
| 60° | 120°/s | 0.75 s | 1.25 s |
| 90° | 98°/s | 1.2 s | 1.75 s |
| 180° | 69°/s | 2.9 s | 3.25 s |

**The floors are Camera's (below),** so a swing is always eased and never a jump. The flash governor is 60°/s today. Over 65°/s needs the Reduce flashing answer in §9, because the rate is shared. **Even at 60, a small swing is already quick,** which is why this class doesn't have to wait for the reading.

### The small class: 2° to 15°, usually 3° to 8°

| Fires on | Size | What it's for |
| :--- | :--- | :--- |
| **A heavy landing:** a charged blow, a launcher, a knock-back. Never a light or a medium, or it stops meaning anything | 3° to 8° by the blow's weight, from the hit-stop's release | The world jolts round the blow. Pillar 4's weight in the one thing that moves the whole picture |
| **A flight's correction:** a launch or a chase with an arrival, until the rest before contact | Whatever closes the bearing, up to 15° | Keeps an arrival honest (§8) without a big swing, and it can retarget a swing already running |
| **Lining up with a street:** entering a place, or as a swing rests within 15° of a street's bearing | Up to 15° | Puts the plane back on the clear street, which is the cheapest answer to §8's walls |

- **How often: about 12 to 30 a match (§11's addendum), one every 15 to 35 s,** on its own falling score, separate from the big swings' score and the brawl's 45 s of quiet. **Never closer than 1 s (Camera's value), and that one is a rule rather than a score:** it protects the flash limit, which counts changes per second, and it isn't a cost on the player. The score keeps them further apart than that. Together they take under 2% of fight time.
- **They add up, and that's the idea.** The sign of each is the choreographer's, chosen by the swing's score, so twenty 5° jolts can lean a fight 100° toward a town or away from one, with no big swing at all. That's the irregular path Orb enjoyed flying on the map, and it could be most of how a fight wanders.
- **Never from a press.** A jolt comes from a blow that landed, and the gap isn't touched, so it's no dodge (test 4). One swing at a time: a small swing doesn't start during a big one, except a correction retargeting it.
- **Same stops as §2:** none in a beam or its tell, a struggle, a hit-stop (it starts on the release), a finisher, a KO, the intro or a grab's set piece, or with both grounded in a split.
- **Reduced motion:** under Camera's view-side setting the shown heading holds and catches up at the next cut.

### The sweep limits, for a small swing

The 75 units a second limits a sustained slide, and at 57°/s for a pair 150 apart it would cut every jolt. A small swing is over too fast for feet to slide visibly. **So the limit for a small swing is how far the ground moves in total: `r × θ` at most 30 units (0.4 bh).** That allows 23° at 75 units from the pivot, 11° at 150, 5.7° at 300 and 2.9° at 600; further out, it doesn't fire. A swing still eases to rest short of a face.

### What it changes in §2

**The brawl's slow 10°/s swing is now the second choice in a brawl.** Camera has already found slow to be the worst case for land coming round in front, and a jolt does the job in a fraction of the time. Jolts come first, and the slow swing stays behind a switch until Orb has answered proto v2's question 2 (when should it fire?) and seen real fighters.

### What has to be read before any of this goes past 60

1. **Flash:** a city clip with the small class firing at 60 and at 240, both modes, at 16:9 and 4:3. A burst is about 0.11 of the width a tick at the screen's edge at 4:3 and 240°/s, over twice the yardstick, but it lasts only a few ticks, so only the analyser can say. Reduced counts most (RL-208).
2. **Orb, with real fighters:** do jolts help or get in the way of following a fight?
3. **QA:** jolts a match, and the shortest gap between swings.

### Camera's check on §10 (`camera.md` §5), 2026-10-31

**Small swings get their own sweep allowance, on the ground and in the air.** Camera is right that the speed limits would cap them: 240°/s fits only within 1,430 units of the pivot in the air and 18 on the ground, and two standing fighters would stay at 57°/s at any size. But those limits are about a sustained slide, and a small swing is over before one can show.

| | A big swing | A small swing (2° to 15°) |
| :--- | :--- | :--- |
| **Standing** | 75 units a second | **`r × θ` at most 30 units** in all (already ruled above) |
| **Airborne** | 6,000 units a second | **`r × θ` at most 600 units** in all: 15° out to 2,300 units, 5.7° at 6,000, 2.9° at 12,000. So a far correction gets smaller rather than refused |

**Why this can't be abused.** With small swings at least 1 s apart, the most they can add is 30 units a second on the ground and 600 in the air, well inside the sustained limits. A launch's jolt fits anyway: the launcher is the pivot, and the body is still inside the allowance when an 8 to 11-tick jolt ends.

**Camera's floors stand, and they replace my 6 ticks:** 8 ticks with a blow, on the fast-start, soft-landing shape of the camera's impact push, and 12 without, on a smootherstep. Orb saw 240°/s make 5° last 2.3 ticks on a 240 Hz display, and on the laptop at 30 fps that's about one frame: a jump, against Orb's own rule that every move eases. **So only a blow's swing reaches 240, from about 11° up,** and a correction in flight tops out at 141°/s. If Orb wants corrections faster, that floor is the number to move. **Camera's 1 s apart stands too** (above). All of this is past the 60°/s that builds use, except the floors, and it applies once the flash reading allows.

**The sweep limit is ticked by default in proto v2** (`law: 1`). Unless Orb unticked it, the world was often turning slower than the slider said, near the ground and far from the pivot, so their "comfortable at 240" may cover less than it sounds. Worth one word from Orb.

**Orb on the sweep limit, 2026-10-31:** "the swings look fine, I tried them with the limit off". Read narrowly: bars, no fighters to track, and no word on which version or sizes. **So the limit stays in the law as a first value, marked: not felt as a problem by Orb on bars; re-judge with real fighters.** Feet skating and flights outrun can only show with real fighters. **The airborne value relaxes to 10,000 units a second, replacing §3's 6,000 and its table.** Research finds 6,000 holds a 180° ask to about 100° over a 6 s flight, peaking at 40°/s, which is the limit working against an arrival for a reason Orb didn't feel. 10,000 is flat out, the fastest a fighter is ever seen to cross ground, so "no new speed in the picture" still holds. By my arithmetic it brings that ask to about 165°, not run: Research to confirm. **The standing 75 units a second, and the small swing's allowances, don't change.**

## 11. One score, a landing's rest, and the map (2026-10-31)

Orb: "there should definitely be variety, the dynamic elements of the fight should all collectively be used to inform the combat choreographer and the camera control to decide the best time for the swing to occur."

### One score, reading the whole fight

**There's one decision and one score, `DirSwing`'s (`encounter.md` §2), and every kind of swing competes in it,** against "stay", which scores 0. The brawl's slow swing is back on as a candidate, with jolts ahead of it as §10 rules: if a heavy has just landed, the jolt is the brawl's swing. **§2's fixed triggers become where a candidate is offered, and its 45 s of quiet becomes part of the recency term rather than a gate.**

| What it reads | Terms |
| :--- | :--- |
| **The moment** | How good a beat this is: a launch's release, a chase's start, a form's pause, a set piece's end, a lull after a knock-back, a heavy landing |
| **The fight's state** | Encounter's cheap list: what's running, the brawl's run and pace, the press read, who's winning (a comeback, a first brink), tier and power, altitude and speed, how long since anything big happened. **And for timing only, `f.anguish`, `f.menace` and `S.mood` (below)** |
| **The place** | Encounter's arrival, personality (standing buildings and wear, **never people**: RL-213), lean, street, behind the plane (§9), and tall land in front |
| **What fits** | The flight's time, the gap, who's standing, by the rate law |
| **Variety** | Below |

**What's fed by the toll (Legal's RL-215).** `S.mood`, `crowd`, `f.menace` and `f.anguish` take in casualties, so they carry conditions:

| | `f.anguish` | `f.menace` | `S.mood` | `S.crowd` |
| :--- | ---: | ---: | ---: | ---: |
| **Timing:** whether, when, how fast | Yes | Yes | Yes | **Never** |
| **Direction:** where | Yes: it leads the hero toward emptier ground, measured in standing buildings and wear | **Never** | **Never** | **Never** |

- **Timing moves a swing earlier or later and never raises the total.** The budget stays 6 to 12 swings and 3 to 8% of fight time (addendum below). So these terms change a moment's weight and pay for it in recency, rather than adding score overall. This is why the fight's tension can inform when the world turns (pillar 5).
- **The villain's direction reads buildings and wear only.** A rising toll must not feed a loop that takes the fight toward more lives lost.
- **The one-way rule:** no input makes a rising toll yield more, longer or better swings, or steer toward people.
- **QA's batch checks it:** no positive association between the civilian toll and a match's swing count or swing time, and a run with the civilians removed swings the same number of times, within one. **RL-215 stays open until that batch passes,** so these terms go behind their own switch, on for the batch and off by default until it clears.
- **Encounter's lint changes to match:** it names `crowd`, `popAlive`, `popNear`, `popHist`, `pop_mult` and the toll, and lists the allowed scalars by name, in place of barring `S.mood`, `menace` and `anguish` outright.

**Shared with Camera, in one direction.** The sim decides and never reads the camera (§9). So the two share a table of moments and a feed: the moment terms are data that Camera helps set, its comfort needs go in as terms the sim can read (the gap, tall land, both grounded), and the decision goes out through `DirCamIntent` with the cause and the planned rest, so Camera shoots it rather than guessing. Camera can't veto a swing, and it can ask for a moment's weight to change. Every ask prints its feed line, taken or not, so any swing can be explained.

**Variety is a goal, as a term and a read.** The score marks down what was just done: the same cause, size, direction or biome, as soft costs with no quotas. **QA's rows, first values:**
- across a batch, launch at most 50% of big swings and any other cause at most 40% (addendum below), and at least three causes in most matches;
- sizes spread, not bunched: no more than half of big swings within any one 30° of size;
- biomes seen in a match clearly above the same seeds with swings off;
- the same planet and fighters on different seeds taking visibly different paths, from the map's trail.

The 6 to 12 big swings stand as a band the score has to land in, with fight time read at 3 to 8% and jolts at 12 to 30 (addendum below). Simulation's run reached 29% of fight time on all causes, but on its own driver, not this score.

### At rest before a landing (`simulation.md` §8)

- **A planned landing:** the swing rests at least 0.35 s (21 ticks) before contact, §9's rule, so the ease starts earlier still: about 31 ticks ahead on Camera's 10-tick ramp out. That more than covers Simulation's 20, and planners use the predicted contact. **Simulation's run shows this isn't optional:** 26.8 units a tick under a grounded fighter, against a 7.5 limit.
- **An early landing, on a collision: an instant stop, not a brief overspeed.** Overspeed is exactly the skating the limit exists to prevent, at 87 units a tick for a body 5,000 out, and he'd snap up. **The rule is general: the moment a fighter becomes standing, the rate is clamped at once to the rate law, without easing.** So a landing near the pivot may hardly slow it, and a far one stops it.
- **This is the one exception to test 5's "no instant change".** It has the reason Orb's camera rule asks for: it's on the impact, a cut on action, covered by the landing's push and shake. A glance or a ricochet that leaves him in the air changes nothing. QA counts these, and they should be rare, since most contacts are planned.

### The map, an exception to `minimal-hud.md`

Orb: "the minimap with the trail showing the path around the planet was a nice detail and definitely helped with the sense of crossing the planet." It earns its place because no part of the fight can carry this: only a map shows where you've been. **It's allowed because it's at the edge, not because the rule has loosened.**

| | The fight's version |
| :--- | :--- |
| **What it shows** | A small globe with the planet's own land, the fight's trail for the whole match, and where the pair are now (one point when together, two when apart). Cities as faint specks, because they're what a player reads a route by |
| **What it doesn't show** | Where a swing is going, or any destination: the arrival is the fight's to reveal. No numbers, no labels, no pointer, no icons. No hint of when to act |
| **Where** | A corner at the edge, clear of the plates and the legend, and never on, over or between the fighters. If a fighter's box reaches it, it gives way, as the inset does. One per screen in a split, not crossing the divider. UI chooses the corner |
| **How it moves** | The globe turns to keep the pair in view, so the near side always shows the present. **Small enough that its whole area stays under the flash analyser's threshold (2.8% of the frame at 1,024 by 768),** so it can't count however fast it turns. No flashing, pulsing or fades |
| **The planet strip** | **It replaces it.** A strip assumes one loop, which stops being true once the line swings. **The toll's tint doesn't move across yet:** a map coloured by lives lost is a new picture, so that goes to Legal first |
| **Settings** | On by default, with an off switch. Render-only: it reads the sim's frame and never writes to it. It isn't drawn during an intro, a finisher or a KO |
| **After the fight** | **The whole trail on the results screen,** at full size. It's the payoff for the sense of crossing: the route this fight took round the planet |

**One player's word on bars,** as with everything else here, and on the prototype's map: Orb should see it over real fighters. UI builds it, and it goes through the look gate.

**The weight of Camera's `read(S)` in §11's score (`camera.md` §5): 6, a first value.** So its -1 to +1 is worth up to 6 either way, on Encounter's scale where the best place kind scores 5 and a full arrival about 16: a good or bad moment can decide between places or put a modest swing off, but can't stop a strong arrival or start a swing to nothing. It's the shared moment term §11 describes.

### Addendum: the bands, against the real swings (2026-10-31)

Encounter's reads of `DirSwing` (`docs/director/pending/swing`): 6 AI against AI matches, gen 3, capped at 7 minutes, read twice as its build changed. The second read is the one that counts here. It's small and has no player in it, so QA's batch is still the verdict. **These replace §2's and §11's figures where they differ.**

| Band | Latest read | Ruling |
| :--- | ---: | :--- |
| **Big swings a match** | 7.67 | **6 to 12 stands.** It's the number a player feels |
| **Share of fight time** | 4.17% | **3 to 8%, in place of 10 to 15%, read as a result and never a target.** My old band needed a mean swing over 5 s, which at a launch's 60°/s is past the 180° limit. It was my arithmetic, not anything Orb asked for. No swing is slowed or lengthened to reach it. 3% is about §7's smallest version (12.6 s of 7 minutes), and over 8% comes back to me and Performance |
| **Share by cause** | Launch 43% | **Across a batch: launch at most 50%, any other cause at most 40%.** "At least three causes in most matches" stands. 50% holds, since the score now meets it, and my earlier 60% for the first read's 57% is withdrawn. It's read across a batch because a limit per match is noise at about 10 swings |
| **By cause, a match** | Launch 3.3, flights 1.7, brawl 1.7, form 1 | **Launch 2 to 5, flights 1 to 3, brawl 1 to 4, form 0 to 3,** still inside the 6 to 12. Forms depend on how often anyone transforms, so a match can have none |
| **A form's swing** | No world turn in the pause | **It starts on the first live tick after the pause,** at 30°/s and up to 90°, under the rate law. The pause stays still and the swing is its follow-through. §2's "nothing moves, so it's the easiest place" is withdrawn: both are free by then, so it competes like a flight and eases out for a beam or a rival closing. Any orbit during the pause is Camera's alone and turns no world |
| **Jolts a match** | 15.83 (first read 18.5) | **12 to 30, in place of 20 to 40, read as a result.** A jolt has to come from a heavy landing, and none is forced to fill a count. The shortest gap is 5.9 s against the 1 s allowed, so the spacing rule isn't what holds them down. 20 to 40 was a first guess, and no player has asked for more. If Orb wants more after seeing them, the score moves |
| **Sizes** | 24 of 46 at 30° or under (52%) | **The band stands, at no more than half within any 30°, and this read just misses it.** It's the one I won't move, because Orb's picture is a big turn. `data/fight/flight.json` is off at HEAD, and a short flight only has time for a small swing, so read it again with the pacing on before changing the score. Encounter's call 5 also needs a fix: a pick under `bigMin` that runs as a correction belongs to the small class, not the big count |
| **Landings with the world moving** | 4: chase 2, form 2, none on a launch's swing | **Accepted, with no new rest rule.** These turns have no planned landing, so §11's clamp is the rule, and the worst standing sweep reads exactly 75 u/s. QA counts them, and whether the stop looks right is for the look gate |
| **A standing pair at gap 900** | About 4.3 s for 40°, both ways, with Simulation's float fixed | **Not too slow, so the 75 u/s stands and Encounter may keep asking.** With the midpoint as pivot that's about 9.5°/s, which is §2's own 10°/s for a brawl. Nobody has felt it yet |
| **Nudges a match** | 0.33, AI only | **§13's values stand on Orb's "fairly imperceptible".** The AI's count isn't a test of them. §13's 2 to 5 lines a match is a player's figure and waits for human or scripted flights |

Share of fight time and jolts pass only because I changed the rule, not because the score improved. Launch share passes on its own, so sizes is the row to watch.

## 12. Zoom earned by power, and the meteor launch (2026-10-31)

Orb: at base power "the camera would never zoom out this far, it would stay close in and follow the combat up close". At the peak, "a fully charged launch attack landing on a stunned or weakened foe that knocks them diagonally up at high speed, the camera dynamically zooms out and the knocked back character leaves a burning trail through the atmosphere ... even if the fighter is only a few pixels at this zoom level". Their still is a view 53,070 wide. **It's one player's picture on bars, and every value below needs it on real fighters.** Reconciled with Camera's shot (`camera.md` §5) and Simulation's arcs (`simulation.md` §10). The arcs here are my arithmetic on Simulation's law, not a run.

### The ladder: the widest view is earned

**Camera's ladder stands: the lower of the two fighters' tiers,** because Orb's picture is both at peak. A strong fighter beating a weak one doesn't get the whole sky. **It applies only to an upward launch's shot. A brawl's framing doesn't change at any tier, and ordinary launches keep the floors.** The height is the launch's own, so the width follows from it. Half and Close rings scale height and width with the ring.

| Lower tier | Widest view (16:9) | Fighter at 720p | Most height | Send at 60° |
| :--- | ---: | ---: | ---: | ---: |
| 1 | 4,200, today's floor | 23 px | 700 | about 1,400 u/s |
| 2 | 8,000 | 12 px | 2,500 | about 2,600 u/s |
| 3 | 16,000 | 6 px | 5,000 | about 3,700 u/s |
| 4, not a meteor | 32,000 | 3 px | 9,900 | about 5,100 u/s |
| **4, the meteor launch** | **53,000** | **about 2 px** | **16,400** | **about 6,600 u/s** |

Below tier 3 nothing leaves the atmosphere (`rule-of-cool.md` rule 4), and 2,500 doesn't. **The heights are framing numbers:** they're set so the planet fills the frame at the hang, which is what Orb's still shows (`camera.md` §5). Research's exact projection agrees: at 53,000 wide with the launcher at 0.6 of the height, an apex of 16,400 stays in frame for the whole hang, and 20,000 and up for none of it.

### The meteor launch

**Re-ruled 2026-11-01 on Orb's reaction: `docs/design/rule-of-cool-map.md` §2 replaces this table's speed and time, where it lands, and "he comes down almost straight".** It's one written curve (`meteor-arc.md`): 60° up, 74° down, landing about 60° round by default, not 31°, with a parabola landing 36° round on a switch for Orb to compare. It replaces the flatter launch question below. The rest stands.

**It's `rule-of-cool.md`'s feature 19, orbit and re-entry, in its top form, in the shared budget** of 3 planet-scale launches a match, with rule 2's 20 s between set pieces.

| | The ruling |
| :--- | :--- |
| **What earns it** | All of: both fighters at tier 4, the top of their ladders, with at least two transformations each; **a fully charged B**, released at the flash; landing clean on a foe who's **stunned** (a stagger, a daze or a stick stun) **or weak** (past a first brink, or with a broken region). A guard or a perfect block stops it. Missing any part, it's an ordinary launch, and a full launch without the state takes the 32,000 row |
| **How often** | **About one match in two or three, at most about 2 in one.** It's earned, not capped, inside the shared budget. QA first reads how often a match reaches both at tier 4. If it's almost never, the two-transformation gate is the number to move |
| **The angle** | **60° above the ground, as Camera assumed.** Flatter puts his ground over the horizon from the launcher, and the one picture is the point. The stick nudges only which side, and the side with the better arrival is the default |
| **Height and ceiling** | **Apex about 16,400, re-ruled for Camera's framing.** At 53,000 wide that keeps the planet filling the frame at the hang; a 24,000 apex would need a width of 77,600, past Orb's still, or leave the planet a low band. **Well inside today's ceiling,** so no launch-only ceiling is needed and the sky's look doesn't move. **The prototype's slider may move it on Orb's reaction** |
| **Speed and time** | **About 6,600 u/s at the send,** inside today's hardest send of 7,000, not Camera's assumed 10,000. On Simulation's law that's about 11.5 s of arc, so **the flight's pace runs it at about 1.85×, along the same path,** to fit Camera's 6.2 s: about 3 s of climb, 1.2 s of hang at the top, 2 s of descent. So on screen he leaves at about 12,000 u/s. It needs the launch curve (`data/fight/flight.json`, off today) on for this launch at least |
| **Where it lands** | **About 31° round a Whole ring, about 13,200 units, on Research's exact projection (my arithmetic gave 37°). No flatter launch for more carry, as a first value:** carry isn't this launch's job, it's Orb's "diagonally up", and flatter pushes his ground over the horizon from the launcher. Orb's reaction may move it. That's inside the sixth of a loop, so **ruling 3d stands and no Whole ring is required:** a Half ring scales to the same angle. He comes down almost straight. **No swing during the shot,** Camera's first value: a running one rests by the climb's start, and clip 10 can try one. It lands by §11's score on the chosen side, on buildings, terrain, water or a place's scars, and **never people (RL-213), replacing that feature's old "seeks people" line.** So the forecast is one or two candidates, one for each side |
| **The crater** | **The biggest tier 4 allows, and no bigger.** The physical landing is about 5,700 u/s straight down, and on-screen speed doesn't count. **The crater's energy is capped at tier 4's largest impact × 1.5, a first value, rather than worked out from the speed,** so no faster send can dig more. Structures stay under tier 4's `levelCapShare`, and over water it's a splash, with no crater (`rulings-2026-10-30.md` row 11) |
| **What it does to a match** | **One impact of wear and a new place to fight in. A chapter break, not a KO:** it can't end a match by itself, and a burial's free follow-up doesn't come with it. About 10 s from blow to next exchange, so it hardly touches match length. It carries no other reward |
| **Can he recover?** | **Yes, from the end of the hang, at the brake's own price.** That's about 4 s with no control, which is the price of the peak launch and all I'd allow, given Orb's rule on recovering "in a reasonable amount of time". A brake means no impact, no crater and no wear, and the shot ends where he stops (Camera's third ending). **QA's row: at least 60% of them land,** or the window shortens, since a meteor that always brakes loses the picture |
| **How the launcher follows** | **His choice, by input.** He can chase up the trail at the chase's ki price, and the shot follows the shrinking gap. Or he stays, watches, then closes on the landing in its own visible time (pillar 3). The safe ticks after a landing apply, so no cheap hit. **The director doesn't move him** |

**Is this the planet crossing Orb asked about? I said a quarter to a third of the planet in my first draft, and I withdraw that.** It's a show of power into the sky, landing less than a tenth of the way round. **It can't also be the crossing:** by Simulation's arcs, a third of the way round means 45° and about 12,000 u/s, past the ceiling and over the horizon from the launcher, so the one picture Orb described is lost. **The crossing belongs to `rule-of-cool.md`'s feature 22, the round-the-world hit,** a flat launch above everything at tier 4, which is where Simulation's 116° arc, a launch-only ceiling, a Whole ring and a named exception to 3d would go. It isn't ruled here. Ordinary flights, swings, the horizon and the map carry the crossing in most matches.

**Does it pay off pillar 4? Yes, its clearest payoff.** The whole ladder of power ends in something only earned power can do, and early in the match the same press does nothing like it.

### Below the minimum fighter size

**Camera's open question: yes, `R_FLOOR` and `LAUNCH_FLOOR` lift, in this shot only, with these limits.**

- **Only with a trail on the body,** since the trail carries the read: a speed streak at tier 2, burning from tier 3.
- **Only while no blow can land.** Hard test: no contact while a fighter involved is under `R_FLOOR`. The camera's above it at least 0.5 s before a catch, and on a landing it stops at Camera's 8,000 and comes in after the hold, which is under the floor for the impact and is allowed, because the blow has already landed.
- **Eased all the way,** with no cut in the normal setting and no dissolve in any (Orb, 2026-10-18), and read on the flash clips.
- **The trail has a size floor of its own:** at least 3 px wide at 720p, in that fighter's colour, so a player can tell whose it is. The launcher's aura needs the same.

### Not losing track, with no markers

1. **One picture, no split,** while the shot runs. The trail joins them, from where he was hit to where he is.
2. **The trail is the world, not a marker.** It's behind him, in his colour, cooling and hanging in the sky. Nothing's drawn over him.
3. **It's short, and it always comes back,** by one of Camera's four endings.
4. **A player's own input wins the shot.** If the launcher moves or chases, the frame follows.
5. **Sound and rumble carry it** when the picture's far: the roar, then the impact.
6. **The edge HUD is off in the shot** (no chips, both are in frame). The rival pointer returns, and the map's trail (§11) stays.

**What needs reading:** how often matches reach the peak; Camera's clip 10 on real panes, in both flash modes; the arc on Simulation's law, since mine is arithmetic; a burning trail's flash and cost; a planet this wide on the slower levels. **Legal should look at it:** the landing uses the score RL-213 binds, and Camera has asked for Legal to see the zoom back in near a falling fighter.

**For Orb, one question:** the meteor goes up and lands less than a tenth of the way round, with both fighters in one picture. A launch that comes down a third of the way round can't keep that picture. Do you want a second launch for that, flatter and across the planet, or is the meteor enough for now?

## 13. A player's own flight, and the nudge (2026-10-31)

Orb: "a player holding a direction going the maximum speed should always feel like their fighter is reasonably going in the direction the controller input is sending them", with "no situation where they feel confused as to why their character just started turning on their own", but "some coordination happening behind the scenes that gently nudges the player towards interesting landmarks", since they may miss a city "by a few degrees". "Cases like these could often be justified with a voice line."

**This amends §2.** A launch's flight and a chase are the director's and keep their swings. **A player flying flat out by choice is different: while one is, the only swing allowed is this nudge.** First values, none felt yet. It's a new class in §11's score, and a state rule rather than a weight, so nothing can outbid it.

**When it applies.** He's flat out at traversal speed, with the stick held steady for at least 1 s, and his rival is out of reach. A launched body isn't flying by choice, so §12 is unaffected until he has control and holds a direction. A swing already running when he takes control eases out.

### 1. What the player may see

| | A launch's swing | **The nudge** |
| :--- | ---: | ---: |
| **Rate** | 60°/s | **3°/s at most,** eased |
| **How far** | Up to 180° | **6° for one place, and 10° in any 10 s** |
| **What the player sees** | The world visibly swings | **Nothing that reads as a turn:** the horizon drifts sideways about 0.05 of the screen's width a second, taking over 18 s to cross it, against ground flowing up to 2.7 widths a second |

**The test is what the player notices, not the number.** Asked "did your fighter turn?", they should say no. If they'd notice it, the rate comes down. The fighter's place on screen, the stick and the speed don't change at all. If the other fighter is standing, he's the pivot as usual (§2), so his feet don't slide.

**Orb played it (2026-10-31):** "it was fairly imperceptible i think", on about a minute flat out with 34.4° turned at 3°/s. One run, at top speed, on bars. **The values stand.** At half speed 3°/s is twice the share of the land's motion and untested, but the nudge only runs flat out, so half speed gets none. If that's ever extended, the rate scales with speed: 3°/s × speed / flat out.

### 2. What it aims at, and when it gives up

- **Aims at:** the best place within **6° of his heading, between 5,000 and 40,000 units ahead,** by the swing's score: a landmark, a settlement's buildings, terrain worth seeing, a place's wear, a biome he hasn't crossed. It has to be something he could already see on the far land, so the nudge is only ever toward what's in front of him.
- **It gives up when:** the bearing passes 10°, the place is behind him or within 3,000 units, 6° has been spent on that place, his rival closes to reach, or he stops being flat out. Then it eases out and leaves the world where it is. It never turns him back.
- **If nothing qualifies, nothing happens.** A player flying over empty land stays on his line.

### 3. A held stick cancels it

**Any change to what he's holding ends it on that tick:** reversing, changing the stick's direction past its dead zone, or letting go of the stick or the dash. At 3°/s that stop can't be seen, so it needs no ease. **The place he left is then off the list for this flight,** so a player who swerves away is never brought back to it. His choice stands.

### 4. The voice line

**A line may cover it, and is never needed for it (RL-216 allows it through the usual checks).** With voice off, in another language or with the line unplayed, the nudge has to pass §1's test on its own. If it needs explaining, it's too strong. A line can fire as a nudge starts with the place in view, or on arrival, at most once a flight, through the barks' own budget. It's a fighter noticing something ahead, and **it never mentions people or says a fight is being brought to them** (RL-213 (3), ln04). Narrative writes them, and the nudge never waits for one.

**Narrative's questions (`docs/narrative/nudge-lines.md` §5). "No line, no big nudge" agrees with this because there's no big nudge: §1's limit rules one out, for every player, with voice on or off.** I don't take "the line is the licence": the nudge never depends on a line, or voice off would change where a fighter flies.

| Question | Ruling |
| :--- | :--- |
| **The silent size, and the size that requires a line** | **Under 3° of planned correction it's silent. From 3° to the 6° limit a line may play. No size requires one.** Above 6° there's no nudge |
| **How early** | **The bend starts 0.3 s (18 ticks) after the decision, always, line or no line,** and the line starts at the decision. At 3°/s nothing is lost by waiting. A held flight gets no longer lead |
| **How many** | **About 2 to 5 lines a match,** Narrative's guess, as a soft count: a falling score through the barks' budget. If the budget holds a line back, the nudge goes ahead silently |
| **Are AI fighters nudged?** | **Yes, the same pull** (RL-216). Its line is colour from the same budget. If two fighters are flying, either one's stick change cancels it, and the one heading for the place speaks |
| **The classes the picker can report** | From World's place list: `home`, `tower`, `high`, `ridge`, `water`, `coast`, `open`, `wear` and `wreck`. `seawall`, `road`, `hulls` and `cranes` wait until World's list carries those structures. **The class picks the line and never the place.** A fighter with no line for a class stays silent, and his own ground gets no extra pull, so a `home` line plays only when the same score happens to pick it |

### 5. The chase

**The pursuer still reaches him, and nothing about the gap changes.** Both are on the one line, so the nudge carries the pursuer too, with no steering of his own, and attacks close as before (pillar 3). **It gives no help to either side:** no speed, no slowing, no shelter on arrival. The escape stays the gamble it was, and the nudge never starts from a press, so it's no dodge (test 4). When a human is chasing a fleeing AI, the chaser's stick is being held too, so the same limit applies. An AI flying by choice with no human holding a direction gets §2's rates.

### 6. What it reads, and Bolus's meter (Legal's RL-216)

- **It reads structures, terrain and wear only,** never `crowd`, `popAlive`, `popNear`, `popHist`, `pop_mult` or the toll, so a city counts by its buildings and not its people. Encounter's scorer has to use a structure count, not a settlement's population field, and it goes under `swing_legal_check`.
- **It's the same pull for every fighter and mode.** No hero-away, villain-toward split, and no `f.anguish` or `f.menace`. **This takes back my by-fighter row.** Personality stays in §11's swings, and it isn't part of the nudge.
- **It only corrects a near miss.** No pull when a direction is held away from the place, and no hidden steering to a place he wasn't heading for (§2). It never starts a fight, and it never steers a swing or a launch.
- **QA's batch:** no association between the civilian toll and the nudge's strength or frequency, as for RL-215. RL-216 stays open until that passes.

**Bolus's meter runs on wreckage and metal, by mass (`docs/combat/energy-movesets.md`), and never on people.** This settles the flag I raised.
- **Fuel:** wreckage, rubble, debris, scrap, vehicles, machinery, buildings the fighters' blows bring down, power grids, substations, generators, pylons and cranes.
- **Not fuel:** any person, a civilian or crowd count, a rate that rises where people stand, a bonus for emptying a populated block, or a school, hospital or place of worship.
- **A structure gives the same value occupied or empty,** and an occupied one isn't preferred. An industrial or scrap district fills the meter as well as a downtown.
- **The words in the game are "scrap" or "wreckage".** Feeding shows as the grille taking in scrap, with no biting, chewing or swallowing sound (ln02).
- **Lines:** "there's wreckage that way" is fine, and one naming people as the draw isn't, for any fighter. **A neutral line for each fighter** should read as that fighter's own choice, through the usual checks.

**For Orb:** their example of filling the meter in "a populated city" still works, because a city is full of metal and wreckage. But an empty scrapyard fills it just as well, and the people in a city add nothing. I've corrected the older pages that said otherwise (`economy.md`, `roster-twelve.md`, `moveset-rules.md`).

## 14. The Cyborg's fuel: components, ruins and labs (2026-10-31)

Orb: "He should be gather tech components from ruined skyscrapers, and possibly high quality tech components from secret labs scattered around the world, including the antarctic lab. he would be seeking desctruction and still be a real threat." **Paper only, for a fighter who isn't built, and every number is a first value.** RL-216 holds throughout: by material, the same occupied or empty, no school, hospital or place of worship as fuel, and the words are "components", "scrap" or "wreckage".

**The meter's shape.** Hunger keeps its 0 to 100 and its existing steps (`moveset-rules.md`): Scavenger at 30, Kitchen at 60, Assembled at 100, and the drive for the final form. Taunts still add their small amount. Each step is irreversible, so he only ever gets more dangerous.

| Source | Gives | How |
| :--- | ---: | :--- |
| **A ruined building,** brought down by either fighter's blows | By mass: a skyscraper about 12, a mid-rise 6, a house 2. Each ruin gives once, and its heap shrinks away | He has to go to it and press: the grille takes it in over about 1 s, exposed, like charging. A building that falls with no blow from a fighter gives nothing |
| **A secret lab** | **About 40** (the Antarctic lab about 60), once a match each | The same press, over about 2 s, more exposed, at the lab |
| **The drive** | The final form, as now | **It rests at the Antarctic lab, as a first value,** or the furthest lab the arena can reach. Docking takes 2 to 3 s, and Assembled comes first |

**A lab, as a place.** Three to five on a planet, keyed by its seed, with the Antarctic one always there. **A lab is staged as automated, unmanned or evacuated, and nothing reads how many are inside (Legal, joining RL-216).** It's fuel as a structure only, and staff are never a target, fuel or reward, so no line, picture or score suggests otherwise. The meter's words stay "components", "scrap" or "wreckage". It's a structure, so **the nudge knows it as a landmark, with the same pull for every fighter** (a new class, `lab`). A lab that's brought down by blows before he's taken it gives a ruin's value and no more.

**How that makes him a real threat.**
- **Destruction works for him, whoever causes it.** Every tower either fighter brings down is food lying on the ground, so an opponent's own launch into a skyscraper can feed him. He wants to fight in cities and knock them down, and the opponent has to think about that with every send.
- **He grows for good.** The steps never reverse, and what he took decides his weapons: tower steel, a vehicle yard or, from a lab, a rare one only a lab gives (`moveset-rules.md`). No two matches arm him the same.
- **It never reads people.** A city feeds him because it's full of buildings, and an empty industrial district feeds him as well. The civilian bands still bind, and QA's check is that the toll has no association with Hunger.

**The lab run: the planet-crossing payoff.** This is the first reason to cross the planet **in the middle of a fight, by choice.**

- **It's his own command, and it's the exception to "no control steers a swing":** the nudge is too small to reach a lab off his line. A press in free flight, out of reach of his rival, starts it, on an input Controls and Combat choose. His line plays ("there's metal that way"), and the world swings at a chase's 45°/s, at his own request, so nothing about it can confuse him. Then he flies, and §13 applies. It doesn't change the gap, so it's no dodge.
- **The cost:** about 30 ki, ×1.5 for each further run, plus the time. A lab a quarter of the way round a Whole ring is about 4 s flat out, and it can be 8 s or more. The 2 s at the lab is the most exposed he ever is.
- **The reward:** about 40 of a 100 meter in one go, or more than one step, a rare weapon, and the map's trail right across the planet. **It's the best trade in his kit if it lands, and the worst if it's caught.** About 0 to 2 runs a match, a soft result of the cost.

**What the opponent can do about it.**

| Answer | What it does |
| :--- | :--- |
| **Chase him** | Attacks close (pillar 3). Catch him during the gather and it's lost, and he's far from home with nothing |
| **Get there first** | Both are on one line, and **the run shows the lab on both players' maps, the one exception to §11's "no destination",** because he chose it and it's fair warning. Break the lab, and he gets a ruin's value |
| **Use the time** | He's left the fight, so charge, transform or recover at leisure. A rival who ignores him and powers up is a real choice |
| **Fight him out of town** | Open country has nothing to eat, or the proving ground (`moveset-rules.md`) |
| **Don't feed him** | Send him into hills, not towers. Every skyscraper is a decision |
| **Hit him at the heap** | The gather is exposed, and a heap in the open is a place he has to come to |

**Against `docs/combat/energy-movesets.md` and `pending/energy/cyborg.md`.** The fuel agrees: "wreckage and metal, never on people", the grille as his mouth, no biting. **Three things don't, for their owners:**
1. **`energy-movesets.md` line 128 says the villains' casualties "feed their menace or hunger".** That contradicts line 128's own last sentence and `cyborg.md` ("no death feeds his hunger"), and Hunger has to drop out of it. Combat's page.
2. **Near occupied buildings his beam and burst widen to 1.3 (E113).** That's a damage shape rather than a meter, and it predates RL-213. It isn't changed here, but Legal should know it's the one thing in his kit that still reads occupancy.
3. **`rulings-2026-10-19b.md` 2a keeps polar outposts for a later fighter.** The Antarctic lab is a lab rather than an outpost, so World should place it without using up that idea.

I've corrected `spec-wounds.md`'s two older lines that had him feeding near civilians.

**For Orb:** should the drive rest at the Antarctic lab, so that his final form always means a flight to the bottom of the world with the opponent trying to stop him? I think it's the best thing on this page, but it's my idea and not theirs.

## 15. Bodies through buildings: the target, by tier, and what swings do for it (2026-10-31)

Orb loves building destruction, and it's rare on every generation: about 0.6 bodies through a building per 2 minutes of AI fight, 5 of 67 to 70 launches, and 3 of 57 with swings on. Buildings falling read 19 on gen 2, 86 on gen 3 and 27 with swings, and 2 of 8 swung fights left town entirely. **First values, on AI fights. Encounter is measuring why so few launches pick a building, and these targets hold whatever it finds.**

**The match: 4 to 8 sends into a building from a start in town stands (`buildings.md` §4), and it's still unmet.** **Corrected on Encounter's measure: real launches are about 1.7 a minute, not my 3.5,** since 60% of its beats are STAY or KNOCK BACK. So 40% of 7 minutes in town is about 5 launches, and the tier rows below give about 2. Knock-backs at the lever below give about 1 more, and throws and ploughs about 1, so about 4: **the bottom of the band, with no margin.** **New row: 6 to 12 buildings crossed a match,** since chains multiply a send. A chain counts as one send.

| Sender's tier | Launches in town that take a building (in place of 15 to 30%) | Crossed per send, up to `balance-targets.md` §5b's cap | What it looks like |
| :--- | ---: | ---: | :--- |
| 1 | 15 to 25% | 1 (cap 2) | Low buildings and wall slams. Never through a tower (hard) |
| 2 | 25 to 40% | 1 to 2 (cap 2) | Mid-rises, and a tower's wall |
| 3 | 40 to 55% | 1 to 2 (cap 3) | Towers punched, chains begin |
| 4 | 50 to 70% | 2 to 4 (cap 4) | Chains through a district, and towers coming down behind him |

**The levers, in order.**
1. **A knock-back aims at a wall: yes, first.** In town, 82 to 86% of plans with a building in reach already pick BUILDING SMASH, so the planner's preference isn't the problem. A knock-back is 15 of 70 beats on swung worlds and needs no new rule: it's a plain send on `buildings.md` §6.1's ladder, so a wall slam at tiers 1 and 2, into the tower at 3, and through one at 4. It reaches no further than its own distance and chooses only where a wall is inside it. **The stick wins for a player.** Otherwise the term reads standing buildings only, with care as a flat weight and never who is inside. Each slam also marks the building, so the next send meets it a tier higher (§6.1), which feeds falls as well. Combat checks the slam's stagger and first move on so short a send, and QA reads match length.
2. **The swings, below,** since what's left is how often a building is in reach.
3. **More launch beats: not yet.** 1.7 a minute is the fight's pace, and it shouldn't change for this. If the first two leave the band short, the next step is a STAY in town with a building in reach becoming a send, at a low rate, with match length read first.
4. **`bruntPrefer` from tier 1 (my first lever): withdrawn as a lever,** unless Encounter's reads show tier 1 short on its own.
5. **Hero's care is a restraint and stays one (RL-217), but it isn't a veto.** The stick still wins for a player. For the AI, the hero makes at least a quarter of a match's sends, and if he reads under that, the mark-down comes down. **That quarter waits on Legal,** since it could mean less care around occupied buildings. RL-214's old terms aren't extended, and nothing new reads who is inside.

**What swings do for it.** With swings on, a launch's plan already reads the line it ends on, so this is the swing's best job in town. **My §8 street rule would work against it, once it's built:** a line resting on a street has no building on it. It isn't in Encounter's build yet, so it isn't why today's count is low.
- **A launch's swing is exempt from the street score (§8, question 3).** In town it may rest with a building on the line, and that arrival outbids variety. The street score still applies to chases, brawls, forms and anything after the impact.
- **A swing doesn't take a fight out of a town it hasn't used.** Leaving is marked down until the fight has made 2 sends into buildings there. It's a soft term, so a great arrival can still win. **Tightened for a launch's swing, since landing impacts are what swings lose (below):** in a town with fewer than 2 sends, an arrival away from its standing buildings is marked down far enough that "stay" usually beats it, so that launch lands in town. It stays a term rather than a ban, the same for every fighter, it reads standing buildings only, and a player's stick still decides the launch.
- **A swing finds the next town.** After 90 s with no send into a building, a swing's term for standing buildings in reach rises. That's in the recency term, so it doesn't add swings.
- **"At least 25% of fight time outside every settlement" stands.** The fight isn't pinned.

**New rows for QA, on the same seeds with swings on and off:**

| Row | Bound |
| :--- | :--- |
| Sends into a building a match, from a start in town | Swings on at least as many as off (3 of 57 against 5 of 67 to 70 today) |
| Buildings falling | **Swings on at least two thirds of off: the row holds, and it fails today.** Encounter's falls by cause, 24 fights: 57 on against 127 off, 45%. Landing impacts are most of the gap at 23 against 76, and beams are level. That's all tier 1 at 2 minutes, and half of those fights felled nothing either way, so **the verdict is the 7-minute read at all tiers, with the launch swing tightened as above.** If it's still short then, it comes back to me. Swings stay on for Orb meanwhile |
| Knock-backs in town that reach a wall | 25 to 50% |
| Fights from a start in town that leave with no send into a building | At most 1 in 8 |
| First send into a building, from a start in town | Inside 90 s in at least 80% of fights |

**Guards.** Every new term reads standing buildings, floors, mass or wear, and RL-213's lint applies. All of `buildings.md`'s hard rows stand, and a drifting brawl still never damages a building. **The civilian band of 12 to 30% stays a test result, and if it rises, the casualty budget answers rather than these targets.** The front-row structures band (25 to 50% of 47) is a gen 2 number, so QA reads gen 3 before it limits anything.

### Addendum: the first 7-minute read, and what brings a fight to town (2026-11-01)

Encounter's rows, 16 fights, 6 from town, AI against AI, swings off then on: sends 1.75 and 0.56, against 4 to 8; felled 32.8 and 21.0 (64%); knock-backs in town reaching a wall 3% and 0%; town fights with no send 3 of 6 both ways; first send inside 90 s 2 of 6 and 3 of 6; time near a building 13% and 9%. **Most rows miss with swings off too, so swings aren't the main fault. It's a small sample, and my arithmetic below is unrun.**

**The diagnosis.** A planet has 12 cities and 44 towns (`data/biomes/planet.json`), mostly on land, so from most land a place lies within a launch's 13,200 units on some bearing. **So places are in reach; launches just don't land on them.** The planner picks a line, then runs its usual lengths along it, and a town is only a few thousand units across, so landing near one is luck: 34 of 124 with swings off and 20 of 105 with them on. Once a building is in reach the planner already takes it 82 to 86% of the time.

**The lever: a launch picks where it lands first, then the carry fits it.**

| | The ruling | First value |
| :--- | :--- | :--- |
| **Inside an unused town** | A launch lands inside it, as `buildings.md` §3 rules. **Encounter checks that those levers fire on a field world.** "Launches carry far" suggests they don't | 3,000 to 4,000 units, until 2 sends there |
| **Outside a town, or a used one** | When a place's standing buildings lie within the launch's reach on an offered line, its arrival is a real candidate, and **the carry is solved to reach it,** rather than the place having to sit where the usual length ends | Up to ruling 3d's sixth of the loop, by tier's reach |
| **The pull** | §15's "dry" term starts sooner, so a fight doesn't wander for long. It's a soft term, and open ground, sea and mountains still win when they score better | 45 s, in place of 90. **Withdrawn: back to 90 s,** by the next addendum |
| **Leaving** | After 2 sends, a town's marked down for a while, so the fight goes on to somewhere else. **That's the visit:** arrive, break things, get sent on | About 60 s |
| **The stick** | A player's stick still wins the side, and §13's nudge stays their way in by flight | |

**What it costs.**
- **Carry changes.** Launches stop having a fixed length, which is a feel change, behind a switch. The closed form (`rule-of-cool-map.md` §2) makes this exact and needs no forecast, so **this is a reason to cost rows 2 and 3 now;** for physics launches, Encounter solves the horizontal send.
- **Plan time,** on a launch tick that's already 10 to 14 ms: one candidate per place, read once. Encounter's to read.
- **More landings in towns move collateral.** The 12 to 30% civilian band binds (RL-213), and nothing new reads people. If it goes over, the casualty budget answers before this lever does.
- **Less open country.** "At least 25% outside every settlement" stands as the check on being pinned, and the sea's skips must not vanish.

**The sum, by arithmetic:** 12 real launches in 7 minutes. If landings near buildings go from about 1 in 4 to about 1 in 2, and the planner takes 85% of those, that's about 5 sends, inside 4 to 8, before knock-backs.

**The knock-back's wall: yes, move the limit.** "No further than its own distance" was too physical. **A knock-back with a wall inside 1,500 units goes all the way to it,** at every tier, as a plain send on the same ladder. That's about 4× a knock's 262 to 600, as Encounter is reading. It costs a longer knock, up to about 20 bh, and the fight moves further. **But reach alone may not be the fault:** 3% at 4× is very low. A town's line usually runs down a street, so its walls stand off to the side, in depth (750 toward the camera and 2,212 behind). **Encounter checks the lever reads walls in depth as `WorldBrunt.candidates` does,** and not only along the line.

**Do the targets suit a planet this size? Mostly, with a new way of counting.** They were set on a ring where a third of the land was settlement. On a planet, a town is a visit.

| Row | The ruling |
| :--- | :--- |
| **Sends a match from a town start** | **4 to 8 stands.** The sum above says it can be reached. New row: from any start, **3 to 6** |
| **Places visited a match** | **New: 2 to 4,** read from the map's trail. That's Orb's crossing and destruction in one number |
| **Time within 1,500 of a building** | **20 to 35%, in place of 30 to 50%.** The old band came from the old ring, and it would pin a fight on a planet |
| **Town fights with no send, first send inside 90 s** | **At most 1 in 8 and 80% stand.** They're the first impression |
| **Knock-backs reaching a wall** | **50 to 70% with no stick held, and at least 90% with it (re-ruled below),** of those with a wall in reach, not of all those in town. Reach is Combat's `min(1,500, 3 × the knock's distance)`, which I accept, as it keeps a short knock short |
| **Felled, swings on against off** | **Two thirds stands.** 64% on 16 fights can't be told from it |

**I'm leaving the hero's lure alone.** It reads people, RL-214 keeps it for now, and RL-219's terms are for the mark-down only. If the hero's fights still leave town unused after this, it comes back here and goes to Legal.

### Addendum: buildings at every place (2026-11-01, on `docs/world/places-everywhere.md`)

**A correction to my last addendum.** I said places were in reach and launches just didn't land on them. World then found that only about one place in seven has buildings in the sim, so most of those places were empty ground anyway. With every place built, the lever has something to land on.

**The people in a far town.** **They count toward the hero's anguish, by World's place-by-place share when the place is first posed, and they feed nothing else: not today's menace, not `power` from casualties (`collateral.gd`), not Witness, and not mood's aggression.** Orb's pillar 5 says the villain never feeds on civilian deaths and the hero's pressured by failing to protect the city. RL-217 keeps toll-fed stats to voice and the hero's cost, and today's menace is only grandfathered as it stands on the first ring, so a planet of new towns can't widen it. So World's one flag is two: anguish yes, the rest no. **For Legal, through the EP:** as `pop0` grows, the 12 to 30% band's share can fall while more people are lost across a tour of towns, so QA reads the band over the places reached and also as a total.

**The sends sum again, by arithmetic and unrun.**

| Step | Today | With every place built |
| :--- | ---: | ---: |
| Places with buildings a launch could reach | About 1 in 7 of them | **All:** about 54 on a planet, so about 4 inside a launch's 13,200 units on average, and more from land. About 1 on the line itself, and 2 to 4 with a swing |
| Real launches a match | About 12 | About 12 |
| Landings near buildings | About 1 in 4 | **About 1 in 2 to 2 in 3** with the lever |
| Taken, at 85% | | **5 to 7 sends** |
| Knock-backs reaching a wall, and throws and ploughs | | About 1 and about 1 |
| **Sends a match** | **1.75 read** | **About 7 to 9: the top of 4 to 8, or just over** |
| Buildings crossed | | About 9 to 12, inside 6 to 12 |

**That means my 45 s pull is now too strong, so I withdraw it. `dry` goes back to 90 s for the first read.** A visit runs about 1.4 minutes: 2 sends at 1.7 launches a minute and 85%, and about 1 minute of it near buildings.

| | Time in a cycle | Visits in 7 minutes | Time near a building (20 to 35%) | Sends from visits (4 to 8) |
| :--- | ---: | ---: | ---: | ---: |
| With 45 s | 2.2 minutes | About 3.3 | **About 47%: over** | About 6.6 |
| **With 90 s** | 2.9 minutes | **About 2.4** | **About 34%** | **About 5,** plus what lands outside a visit |

**So 90 s fits every band on paper,** including 2 to 4 places visited, and "at least 25% outside every settlement" stands. **The targets stay as they are.** If the read overshoots, the first cut is the lever's score rather than the bands, because Orb loves this and overshooting is the good problem to have. World's cost (about 0.5 s more at load, and a 0.8 ms rise in p99 until Simulation's index) is theirs and Performance's to read.

### Addendum: open sea (2026-11-01, on Encounter's rows)

Fights spend 16 to 20% of their time over open ocean, the longest stay is 85 to 106 s, and 71 to 77% of that is a locked brawl that stays where it starts. **The share isn't the problem, and the long stay is.** A planet's sea should be somewhere fights go, and 16 to 20% doesn't look high (I haven't found a measure of how much of a planet is sea), and the sea's about to get better (`rule-of-cool-map.md` row 35). The problem is a minute and a half of brawl with nothing to hit and nothing changing.

| | The ruling | First value |
| :--- | :--- | :--- |
| **The share band** | **Not tightened to 10 to 15%.** A planet's fight should sometimes be at sea, and today's reading is fine | At most 25%, read not tuned |
| **The stay** | **Yes, a bound.** It's a QA row on the long tail, with no hard stop, so it's always soft | 90% of stays under about 45 s |
| **Lever 1: the planner** | **Yes, first, and it's most of the answer.** A send from open sea scores reaching land or a built place, using §15's carry solved to fit. A brawl ends in a send, and this makes the send count | A bonus, after about 30 s at sea |
| **Lever 2: the drift** | **Yes, only with land in sight, and weaker than offered.** After about 30 s, not 20, a locked brawl's drift eases toward land, but only if the coast is within about 3,000 units. A pull toward land 20,000 units away would never arrive and would only feel strange | Slow, and a held stick cancels it that tick, for every fighter |
| **What resets the clock** | **The sea doing something.** A body hitting the water, a skim, a slam or, once it's in, a parted sea. **So a sea fight that's being a sea fight isn't pulled away.** Only a dull one is | |
| **Also** | The brawl's slow swing can bring a coast onto the line, by the score it already has. Nothing new | |

**Pillar 1 and agency.** The planet stays the arena, with no walls, and nothing forbids the sea. It's soft, and the stick wins throughout: a player who wants to fight at sea just holds the stick or keeps it lively. **The lever gives way as row 35 lands,** so re-read the band then.

**The wall's share: both. The band was wrong, and the number's too high.** It now counts only knock-backs with a wall in reach, so 25 to 50% was set for a different count. But 88 to 92% means a knock-back near a wall is nearly always a slam, and a slam is strong (twice the building's hit, a 24-tick stagger and the first move). And a knock should sometimes be just a knock.

- **With no stick held: 50 to 70%, in place of 25 to 50%.** Bring `knockBack.wall.base` down to reach it.
- **With the stick toward the wall: at least 90%,** because the stick's vote wins.
- **The count decides:** wall slams stay 2 to 5 a match (`buildings.md` §4). If they're over, `base` comes down further. If they're under with this band, it comes back to me.

## Addendum, 2026-11-02: QA's kept-build read

On `docs/qa/cloud-reports/2026-11-02-kept-build.md`. First values, unplayed.

**1. The swing.**
- **Share of fight time: 8.1% is in band.** The band has been 3 to 8% since the second read, as a result and never a target. QA's 10 to 15% is my old band, which I withdrew. 8.1% is at the top, so it's one to watch, and the swing doesn't need more.
- **Variety: drop QA's per-match rows** (no cause over half in 90% of matches, no 30° band over half in 90%). One match with mostly launch swings is a fight that launched a lot, not a fault. **Keep the batch rows:** across a batch, launch at most 50% of swings and any other cause at most 40%, and no 30° band of sizes over half. **Keep the per-match row QA already meets:** three or more causes in 90% of matches with six big swings. QA reports the batch shares.

**2. The civilian band, on a whole ring.**
- **Re-based: 12 to 30% of the people in the places the fight reached,** not of the whole planet. A whole ring has far more people than a slice, so a share of all of them falls with the planet's size, as RL-228 foresaw (4.4% on a whole ring against 26.6% on slices).
- **QA also reports the whole-planet total, as information only.**
- **It's still a test result, never a target** (RL-214). Nothing in the game reads it.
- **Legal confirms the new denominator** against RL-214 and RL-228 before RL-232's maximum-tier read uses it. Until then, the slices' band stands for that read.

**3. Match length: fine.** A median of 7.4 to 7.7 minutes, AI against AI, is inside "five minutes or more". **The p90 limit becomes 11:00,** the time cap, in place of 10:00. The cap ends a match there anyway, so a p90 just over 10 isn't a fault. The p10 stays at least 5:00. A player who doesn't fight back losing in about 3.4 minutes is also fine: the AI simply won.

**Collateral reading lower on the whole ring (info, RL-214, RL-244).** People in reached places came to 7.7%, and 4.0% of the whole planet. **Nothing tunes toward that share.** If fights feel too clean on the globe, the answer is in **structures and ground,** read on the whole ring:
- **§15's rows by tier:** time near a building (20 to 35%), sends from a town (4 to 8), places visited (2 to 4), and felled at least two thirds.
- **The open sea's share** (at most 25%): a fight at sea is clean by nature.
- **Destruction you can see:** buildings broken and craters made **in frame** per minute, by tier, from Camera's in-frame read, since damage off screen doesn't read as damage.
- **The energy model's base tier:** it lowers base destruction on purpose, so the opening minutes are where "too clean" would show first.

If those come back low, the levers are §15's: sends that aim for buildings, and the town and wall levers. **Never the people.** A fight that wrecks a town the people have left still reads as damage.

## Addendum, 2026-11-06: QA's city step one read

On `docs/qa/cloud-reports/2026-11-06-city-step-one.md`. First values, unplayed. The masher row is ruled in `press-decides.md`.

**1. Sends into a building: in band, and the AI uses the wall push.**
- **3.95 is inside its band.** QA doesn't restrict where a fight starts (`clean-rows.js` says so), so the row is my 2026-11-01 one **from any start: 3 to 6.** The 4 to 8 band is **from a start in town** only. QA reads both rows, the town one on the matches that start in a place.
- **Neither band moves.**
- **Yes, the AI leans for the wall push, by personality,** with the same stick a player has. A player should see the computer do the move they can do. It reads standing buildings only, never who is inside, as every building term does (RL-213, RL-217).
- **How often:** in strings with a standing building in reach, as often as that fighter's launches take a building (`balance-targets.md`). That's 40 to 60% for a fighter who feeds on destruction and 20 to 35% for the protector.
- **First, Encounter checks the push fires.** The human push arm didn't raise sends (0.87 to 0.78), and wall slams read 0 in every arm. So either the bot's lean misses the lever, or the lever or the record's class is broken. The wall-slam row (2 to 5 a match, `buildings.md` §4) is the check, for the human slot before the AI's lean is read.
- **`playable-build.md` §4's follow-through** (B toward drives him into the next building) counts as a send when it lands there. It's read again when it's built.

**2. What a visit and "near" mean.**

| Row | Definition | Band |
| :--- | :--- | :--- |
| **Places visited a match** | A place counts once it's visited, **first ring and far ones alike,** each counted once a match. **Visited means the fight broke at least one of its buildings by contact:** a body, a blow, a slam, or a crater or blast made by a fighter within 1,500 units of that building. A beam or blast from further away doesn't count | **2 to 4 stands.** Under 2 is the fault. Over 4 is information unless time near a building is over too |
| **Time near a building** | The pair's midpoint is within **1,500 units of a standing building's footprint, by true distance across the ground** (wrap math on both axes, depth included). It's also no higher than **1,500 units above the building's top.** Sampled twice a second while the match is live | **20 to 35% stands** |

- **World's "reached" is the right test for the civilian band and the wrong one for a visit.** A far place is reached once a fighter comes within 9,000 units of it (`docs/world/places-reached.md`). That's generous on purpose, so every person who could have been at risk counts (RL-244). It counts the places a fight flew past, which is why it reads 23.5. Both stay: reached for the people, visited for the destruction.
- **As I read `records.gd`, QA's "near" sample takes every structure in a 3,000-unit span along the line, at any depth and height.** On a whole planet that counts places off to the side, and fights flying high above a town. That likely explains most of 55 to 75%. QA re-reads with the definition above before anything is ruled on the number.
- **If the true-distance read is still over 35%** with sends at about 4, the fight is near buildings and isn't converting. The lever is then sends that aim for buildings and the wall push above, never a pull away from towns. "At least 25% of fight time outside every settlement" stays as the check that the fight isn't pinned.

**3. The civilians-removed row stands: swings within one.**
- **It fails at +1.87, so RL-215 stays open, and the swing's timing terms that read the fight's tension stay behind their switch, off by default.**
- **The run has to say which term carries it.** Two causes are possible, and only one is a fault:
  - **The hero's lure.** It reads people under RL-214's grandfathering. Removing people moves his fights, and a moved fight swings differently.
  - **A swing term that reads people,** directly or through anguish or menace. That breaks the one-way rule, and Encounter's lint should have caught it.
- **QA re-runs the pair with the lure off in both arms, and again with the timing switch off.**
  - If the gap goes with the lure, it's the grandfathered term, and it goes to Legal through the EP.
  - If it stays with both off, a term reads people. Encounter finds it, and the lint gets the name it missed.
- **The row doesn't widen.** Timing moves a swing earlier or later and never raises the total. A gap of two a match says that isn't true in the build.

**4. The civilian base, noted as a result.** AI against AI, the people lost in the places reached read **8.0%** (7.1 to 8.8), with the levers 4.4 to 7.2%. That's under the band's 12% floor before any lever. **It's a result, not a fault, and nothing tunes toward it** (RL-214, RL-247). Nothing about bystanders changes. The band's top stays the guard: no match went over 30% in 360. If fights feel too clean, the answer stays structures and ground, as ruled on 2026-11-02, **never the people.**

## 16. The landmark swing and the launch cone (2026-11-28, brief 3; Encounter's `docs/director/launch-swing-world-needs.md`)

**The question.** The launch cone (`launch.json` `knockBack.wall.wallCone` 20, `buildings.md` §10) caps every launch's own swing at 20°. That's why 0.1.1's launch swings were all under 20°. Brief 3 wants a launch to swing toward the biggest landmark in view, and a city in view sits 64 to 116° off the line. Encounter plans that, behind `swing.json` `landmark.enabled` (off on main), the landmark swing ignores the cone, while the cone keeps aiming walls.

**Ruling: confirmed, for launches with no target of their own.**
- **Under `landmark.enabled`, a launch's landmark swing isn't capped by the cone.** Camera's rate law (60° a second) and the never-lost rules still hold, and the directive's floor of 20° stands.
- **The cone keeps governing what a launch is aimed at,** as now: walls, a BUILDING SMASH, a MOUNTAINSIDE, any aimed send, measured from the blow's line at the contact tick (`buildings.md` §10, reading 3).
- **A launch the planner aimed at a target keeps the 20° cap.** The planner picks first, and the landmark swing runs only when the picked candidate has no target. Two reasons:
  - It's the directive's own condition: the city wins "unless the launch is aimed elsewhere".
  - A bigger turn during the flight would carry the aimed target off his line. That's why `swing.gd` caps it today.
- **Why it's safe to lift the cap there:** the cone was written against background ricochets, a fighter flung off into the depth to hit a wall. A landmark swing turns the world behind the fighters, so on screen he still flies the way the blow sent him, and the city comes round into the fight's plane. That's the feature Orb asked for (Taking the fight to the city: try the automatic swing first).
- **If no landmark fits the flight** (the turn can't finish at the rate law), the swing takes the next one that does: a city, then a town, then a peak. If none fits, there's no landmark swing. There's never a swing under 20°, and never one left half-turned.

**QA's rows (with `landmark.enabled` on):**
- launches **aimed** more than 20° off the blow's line: still **0**;
- landmark swings past 20° on a launch the planner aimed at a target: **0**;
- the directive's acceptance: with a city in view, a launch ends with that city in the fight's plane in at least 8 of 10 seeded tries.

**The launch kind when a landmark is picked: ruled below (§16a).**

### 16a. The long-kind bias (2026-11-28, Encounter's probe, `docs/director/runs/0aa68c72/launch-probe/`)

**What the probe shows** (main, computer against computer, Easy and Medium, 88 launches):
- A turn needs 1.67 s of flight at the lens's near edge (64°) and 2.1 s straight behind (90°).
- **Only two kinds with no target carry it:** UPPERCUT (11% of launches, 3.24 s, always fits) and SMASH ACROSS (25%, 2.33 s, fits the near edge 21 of 22 times and straight behind 12 of 22).
- DRIVE DOWN, the most common kind (30%, 0.72 s), never fits.
- A built place came up behind the fight inside the lens at 32 of 88 launches. One that fitted the launch actually chosen came up at only 9.

**Ruling: a fit term in the planner, behind `swing.json` `landmark.enabled`.**
- **When the swing has a landmark for this launch,** it gives the planner the flight time its turn needs (T, at the rate law). Each candidate **with no target** whose own planned flight lasts at least T gets a bonus by the landmark's kind:
  - **a city +30, a town +20, a peak +10;**
  - for the best landmark that candidate fits, once.
- **Use the plan's own flight time,** not the kind's average. A SMASH ACROSS that fits gets the bonus and one that doesn't gets nothing, which is what the probe's 12 of 22 straight behind asks for.
- **What stays as it is:**
  - **Candidates with a target** (BUILDING SMASH, CLIFFSIDE, PROP SMASH, TREE LINE, MOUNTAINSIDE, aimed sends) keep their scores and can still win. That's the directive's "unless the launch is aimed elsewhere".
  - **The stick's lean** still picks the family (up, across, down). A player who holds down gets DRIVE DOWN and no landmark swing: his choice wins.
  - **Noise, variety and personality** stay as they are. The care term still scores the landing.
- **The same for every fighter.** The term reads only T and the candidate's plan, not tension or places (Legal's RL-213 to RL-216 shape).
- **Why +30:**
  - A fitting UPPERCUT (10, or 22 near the ground) or SMASH ACROSS (8 and up) has to beat DRIVE DOWN (18 in the air, plus 4 a tier, plus its depth term), with noise of 8.
  - +30 does that nearly always.
  - It can still lose to the repeat penalty (20 for the same kind as the last launch) or to a strong aimed target. Both are fair: variety, and "aimed elsewhere".
- **Shares, roughly** (landmark-fitting moments are about a third of launches): UPPERCUT to about 20 to 25%, SMASH ACROSS to about 30%, DRIVE DOWN down to about 20%. No kind is near half.

**Data:** `launch.json` `landmarkFit` (Encounter's file):
```json
"landmarkFit": { "bonus": { "city": 30, "town": 20, "peak": 10 }, "_note": "Game Design, ring-any-angle/game-design.md section 16a: read only while swing.json landmark.enabled. A candidate with no target whose planned flight lasts at least the swing's needed turn time gets the bonus of the best landmark it fits, once" }
```

**The acceptance** (the directive's 8 of 10, made countable):
- **The tries:** a neutral stick, a city behind the fight inside the lens, and nothing to aim at in the blow's cone within reach. In those, at least 8 of 10 seeded tries end with the city in the fight's plane.
- **Also reported, with no band:** the same with a target in the cone (how often the city still wins), and the kind shares over the batch. No kind may be over half.
- **If it's under 8 of 10, the levers in order:**
  1. the city's bonus up 5 at a time, to at most 45;
  2. then the repeat penalty halved for a candidate that fits, when a landmark is picked.
  - Never a forced pick, and never the cone.

**"By tier and row":** one row per kind with its tiers is what I meant. Tier 4 not coming up is fine: a higher tier's launch flies further, so it can only fit more.

### 16b. The landmark send and the chase (2026-11-30, Encounter's `docs/director/runs/9c2cce86/chase-chain/README.md`)

**What Encounter found.** With `landmark.enabled` on, 16a's bonus makes nearly every heavy send that opens a chase an UPPERCUT (all 8 of seeds 1 to 8). At the chase's first catch, high up, the planner picks DRIVE DOWN on its own (44 against UPPERCUT's 17). He lands before the next tap and the chain ends at one catch. With the swing off, five of the eight seeds already do the same; only a PROP SMASH send chains all four taps.

**Ruling: keep both. The catch keeps him up, and the swing's bonus stays.**
- **On a neutral stick, a tap chase's catch never sends him down.** Driving him down is the player's choice: B at the catch (`power-scale.md` section 4, "B drives him down"), or the stick leaning down. That's the rally's rule (10-26 item 32, `DirRally.linkNoDown`: "on a neutral stick no link's send is down, the spike aside") extended to `chase.tap`. It's the same family rule as 16a's "the stick's lean still picks the family".
- **Aimed candidates keep their scores** at a catch (BUILDING SMASH, MOUNTAINSIDE and the rest): a building that answers back can still end a chain. QA counts how often.
- **Not the other lever (no landmark bonus on a send that opens a chase):**
  - For a player, a send is planned before any chase press exists (the tap comes inside `nextTicks` after it), so the planner can't know it opens a chase.
  - It would also take the city swing away from heavy sends, which are the ones Orb asked to carry the fight to the city.
  - With the catch keeping him up, an UPPERCUT send chains as well as any other.
- **One catch is not fine.** Section 4's aim is 2 or 3 catches at base and 3 or 4 at the top, as ki allows, and each press is a blow.
- **What it plays like:** he's sent up as the town swings round into the fight's plane, the chase keeps him in the air, and the player's B brings him down toward it.

**Data and code (Encounter's):** `DirRally.linkNoDown`'s condition also holds while `chase.tap` is on, for a chase's catch. No new number.

**QA's rows** (Camera's `chase_rush_check`, with `landmark.enabled` on and off, seeds 1 to 8):
- a neutral stick with X or Y taps inside the window: catches ≥ taps − 1 after any send kind, aimed catches excepted and counted;
- a B at catch k sends him down, and the chain ends there;
- the stick held down at a catch gives a down send.

With the rule in, the chain row no longer needs the swing pinned off.

**Follow-up (2026-11-30, Encounter's `docs/director/pending/chase-keep-up/README.md`): a B or a held-down stick always sends him down.**
- **What Encounter found:** in 5 of 16 probe chains (UPPERCUT sends, swing off), an aimed PROP SMASH that goes up outscored the down send after the player pressed B or held the stick down.
- **The ruling:** the player's ask wins over the planner's aim. At a tap chase's catch, with B or the stick leaning down, a candidate that doesn't go down is struck, aimed or not. Use the same test as the keep-up strike (`uy` under −0.3 is down), and the same scope (a player's tap chase).
- **An aimed candidate that goes down keeps its score:** a building or a prop below him is still a fine place to put him, and it's what was asked.
- Together with the keep-up rule: a neutral stick never goes down, B or a stick held down always does, and the landscape picks the place within that.

**After an UPPERCUT send, chains end at 2 on an aimed catch (X taps): within section 4's base aim of 2 or 3. Accepted.**
- A prop that answers back is a fair end.
- QA's re-read counts chain length by send kind across the batch's scenes, not only the probe's. With the swing on, every chain there ending at exactly 2 would be sameness, and that comes back to me.

## 17. The ring rests under a throw along the ground (22 December 2026)

**The rule, the Executive Producer's, for the 26 December copy:** from the release of a player's throw along the ground until the thrown body has stopped, the ring eases to rest and no new turn starts, whatever asks for it. Encounter builds it behind a switch.

**Why:** in 46 of Combat's 96 first throws the brawl's slow turn carried on under the slide, by up to 24° ([the-throw.md](../../combat/the-throw.md) §8 and §11). The ground drifted sideways under a body going straight, and the trench ended up beside its way. A beam already stops a turn for the same reason: "otherwise the groove curves" (§2).

**It breaks nothing ruled here:**
- **A launch's own turn:** the throw never had one. It's a drive down, which never lasts long enough for a turn (§16a). A throw into a building within 10 bh is over too soon as well, since a turn has to rest 0.35 s before contact. Every other launch keeps its turn.
- **A player's own turn:** Up on the D-pad and the right stick held up or down both belong to Pile-On, where this throw is off, so they can't meet it today.

**What the builder needs to know:**
- **The ease is the usual 10 ticks out.** The turn keeps what it had done by then.
- **Hops are part of the throw.** The ring stays at rest through them.
- **The rest ends when the slide does, whatever ends it:** the body stops, hits a building, is caught or struck again, or is back in control. A ring must never be left waiting for a stop that doesn't come.
- **A refused turn isn't saved up.** After the stop the usual moments ask again, and the score decides. The end of a throw is one of those moments itself ([23 October](../../design/rulings-2026-10-23.md) §3).
- **If the throw ever comes to Pile-On:** only the ring the thrown body is on rests, and a player's own press for a turn waits for the stop. It's never lost.

**The hold before the release still turns the ring,** by 4 to 11° in 38 of the 48 throws at tiers 3 and 4. That's fine for now: you see the line as you let go, and the body goes along it. It does leave the clear stretch World picked by a little. If that starts to cost good throws, the ring rests from the top of the hold instead.

| Row, Combat's 96 first throws, switch on | Passes when |
| :--- | :--- |
| Turn of the ring, from 10 ticks after the release to the end of the slide | 0° in all 96 |
| Depth 3 bh before the stop, read where the body really went | At least the copy's lower limit in every throw on the ground there (13, 10 and 3 were under it at tiers 2, 3 and 4) |
| The ring's next turn after a throw | It can still turn: none is stuck at rest |
| Big turns a match | Still 6 to 12 (§11) |
