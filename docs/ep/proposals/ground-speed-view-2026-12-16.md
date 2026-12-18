# The ground, the speed, the view and the course

From your stand-in, written the night of 15 December for your check-in on the 16th. It answers your playtest of copy 355e8646, and it is built on five reads the team wrote overnight: Rendering on the crater and the ground, Research on ways to draw damage, Camera on the view from height, VFX on speed effects, and Game Design on the course. Everything here was on paper when I wrote it, and the one thing run was Rendering's test of the crater fault. Since then the swing in each rest has been built (17 December); the course section says where that stands. Numbers marked "measured" are the team's; the rest are arithmetic or my guess, and say so.

## The short version

1. **The ground: draw the damage in the ground's own pixels first, and break it into real slabs for the biggest blows later.** Cracks, fault lines and burns are drawn by the ground itself, fixed to the planet, so they can't stretch or slide. Real pieces that tip, sink and lift come last, for the top power tiers, on the desktop builds first. That is my pick of three ways, in the order Research recommends. It answers both of your questions: yes to dynamic texturing, as the core, and yes to a kind of tessellation, for big damage only.
2. **Healthy ground shows faint seams, and those seams are where it breaks.** Together with un-greying the band in front of the fighters, that gives the ground its depth and tells you the camera's angle.
3. **Flying up, the camera tips down a little to keep the ground.** A subtle tilt keeps ground in the picture about three times as high as today. To go higher, the cheap lever is a steeper tilt at the very top, and you'd judge how far that can go before it stops being subtle.
4. **A move too fast to see leaves a drawn record of itself.** You saw no after-images because in Pile-On your lunge has almost none. VFX's pick, which I back: solid copies of your real pose along the path, a hard tracer, a stretched body in flight, and a sharp stop.
5. **The course turns three ways:** a big swing in each rest between waves, a small tip when a heavy fells an enemy, and, last and with care, a slow lean while you travel so a lap never closes. Your own turn on the stick is dropped: on 18 December you chose the right stick for attacks only.

The four picks are at the end, with your answers of 18 December.

## What you said

> the terrain geometry seems to shake and quiver while my character moves and the camera angle changes. I can also see cracked ground textures morphing and stretching in unintended and undesirable ways, ground textures should be more dynamic and the cracked ground system needs a full overhaul

> can dynamic texturing create the illusion of cracks, fault lines, damaged ground, and more? would some form of tessellation be an effective, efficient and emergent method that we could combine with destructibility?

> all three screenshots illustrate the flat, grey texture of the ground. its hard to tell if the camera is intersecting the ground or what the angle really is, it just looks flat and depthless even in motion.

> when I fly straight up the ground disappears too quickly, and I don't get to admire a view from up high.

Earlier, on the same subjects: "pavement should crack and shatter differently from dirt" (October). Recorded from you in September, not as quotes: destruction must be impressive, with cracked and split ground; craters are round bowls with raised rims, not slots through the ground. In October you picked, for the world reacting as power rises: rubble floating upward, and ground cracks spreading where a fighter stands.

## What's wrong today

This is Rendering's read of the code, and their test run has since measured it.

- **Why the crater quivers.** So that nothing in front of the fighters hides the fight, the game presses all the ground in front of them down below the camera's line of sight. Your crater was in front. That line is measured again at points that travel with the camera, so a still crater comes out a little different on most moving frames. Measured: the worst point in front of the fighters moves about 3 pixels a frame as a rule and 18 at its worst. With the measuring points fixed to the planet, that falls to about half a pixel and 3, about five times less. The camera's shake turned out to matter very little.
- **Why the strips stretch.** The test run settled it: the pale strips are the crack webs. They are thin ribbons laid on the ground before it is pressed down, so they are left floating above it, by up to nearly two body heights, and they slide as the pressed ground moves under them. They are also made wider on screen so they don't vanish edge-on. And the paving's crack pattern is tied to the fight's line and not to the planet, so it slides when the line turns.
- **Why the ground is flat grey.** That same band in front of the fighters is lit flatter the more it is pressed, and pulled more than half way toward a single tone. Rendering calls it most of the grey in your screenshots. The rest: an almost even grey for city ground, no shading where things meet the ground beyond the fighters' own shadows, and no fine detail.

The rule that fixes all three:

**The ground's shape and marks depend only on the place and on what was done to it. Never on the camera.** Ground in front of the fight still has to stay out of the way, but by a rule fixed to the place.

Rendering has three small fixes for the bug itself, each behind its own switch: take the shake out of the ground, fix the measuring points to the planet (the one that matters most), and press the crack ribbons down with the ground they lie on. Those come first and don't wait for anything below.

## Three ways to build the ground

| | **A. Painted damage** | **B. Paint first, real pieces for the biggest blows** (my pick) | **C. Carved ground** |
| :--- | :--- | :--- | :--- |
| **What it is** | Cracks, fault lines, burns and bare earth drawn by the ground itself, per pixel, from the game's own damage records. Each mark is fixed to the planet where the blow landed | All of A. Then, for the top power tiers and special blows, the ground near the mark is split finer and broken into real shapes: rifts, fault steps, tilted slabs | The game re-cuts the ground finely wherever it's damaged and carves real grooves into it |
| **What you'd see** | Crisp cracks that stay put and grow outward from a blow, different on pavement, earth, rock and ice. Good from above, from afar and close up. A crack's depth is a dark throat with a lit far lip | The same, and after the biggest blows the ground's own skyline is broken: a rift you can see into, a step where the land dropped, slabs heaved up behind the fight | The most lifelike holes and grooves |
| **Cost to build** (my guess) | Small. Rendering calls it today's crack pattern done properly, with no new shapes to draw. Research calls it the biggest look for the cost | A's cost, then a medium piece of work later: Rendering, with World for the fighters' footing | Large, and it keeps costing |
| **Cost to run** | Lowest: arithmetic per pixel, no extra memory. Unmeasured | A's, plus about four times the ground detail just round a big mark. Unmeasured | Highest, in bursts, on the processor |
| **In the browser** | The same drawing, so the same look | The paint is the same. The real shapes come to the desktop builds first. In the browser the same features are painted: a fault step as a lit band beside a shaded one | Worst. The ground already costs a measured 4.6 thousandths of a second every frame there, and re-cutting adds bursts on top. It would fall back to A |
| **Risk** | Close up and side-on, a big crater's surroundings still lie flat | Fighters' feet: see below | Your quiver is this family of fault. More re-cutting means more chances of it |

### Your two questions

**Can dynamic texturing create the illusion of cracks, fault lines and damaged ground?** Yes, and Research and Rendering both say it should be the core. Drawn by the ground itself and fixed to the planet, the marks are the ground's own pixels, so they can't stretch, slide or float. It is also the cheapest way and the one that looks the same in the browser. Depth inside a crack is faked with a dark throat and a lit far lip.

**Would some form of tessellation work, combined with destructibility?** Not the kind a graphics card does by itself: our engine doesn't offer it, in the browser or anywhere. The equivalent is more ground detail where it's needed, which the game already does near the camera and could do near damage. Research's advice, which I take: that is worth it for big features, such as rifts, fault steps and tilted slabs at the top power tiers. It isn't needed for cracks, which are already as wide as the ground's finest detail.

### Why B

- **It's emergent, as you asked.** Nobody draws a crack by hand. Every mark grows from a blow's own record: how hard, how deep, what the ground is made of, what caused it. Research's rules for fault lines use only what the game already knows. A chase that leaves a line of craters links them into a rift. A big crater's wall collapses into steps. A fault runs out from a big rim along the grain of the land. A slide on paving breaks slabs along its path.
- **Bigger power breaks more.** Low power tiers crack the ground near the blow. Only the top tiers and special blows throw faults across the land, and only they heave real slabs. So the ground itself shows how strong the fight has become.
- **It can't stretch or slide.** A mark is drawn where the blow landed on the planet, and nothing else decides where it is.
- **It suits the look you chose.** Flat colour and hard edges. A tilted slab is a hard plane that catches the light differently from its neighbours.
- **It breaks by material.** Your "pavement should crack and shatter differently from dirt" is already written down as a table of crack styles, one per kind of ground: a star, rings, polygons, tilted slabs, roots, a glowing star. Nothing in the game draws from that table yet. This would.
- **It gives your power-up picks a body.** Cracks spreading where a fighter stands is a web growing all the way round them as they power up. Rubble floating upward waits for the real pieces.
- **The sim doesn't change for the paint.** It is a way of drawing the damage the game already records. It reads it and never writes it, so replays, rollbacks and two PCs all agree.

**The feet rule, and why real pieces come last.** Fighters stand on the ground the game computes. If the picture shows a slab heaved up where the game thinks the ground is flat, feet sink into it. Research flagged this, and it is how the early clipping faults happened. So real shapes wait until the ground the feet follow carries them too, and that is World's and Rendering's work. Until then, on the fighters' own line the ground is drawn exactly as the game computes it, and nothing in front of the fighters rises high enough to hide them.

I first put real pieces in the middle of this plan. Research's survey moved them to the end, and I think that's right: cracks don't need them, and the paint gives you most of the look in every build.

### How it arrives, in steps you can see

| Step | What you'd see | Size |
| :--- | :--- | :--- |
| 0 | The crater stops quivering and its cracks stop floating and sliding (Rendering's three fixes) | Small |
| 1 | **Cracks in the ground's own pixels.** Spokes, rings, polygons or slab outlines by kind of ground, bigger with a harder blow, growing out from the centre by the tip advancing, never by fading in. Today's ribbons and sliding pattern are retired | Small to medium |
| 2 | **Depth on healthy ground** (next section), together with step 1 if it can be. Every screenshot you sent changes | Small |
| 3 | **A damage map near the fight,** once marks are many: wreckage that overlaps merges, long faults are kept, and craters beyond the nearest sixteen keep their marks | Medium |
| 4 | **Real shapes for the biggest blows,** desktop first: rifts, fault steps and tilted slabs at the top power tiers, with the fighters' footing carried along | Medium, later |

Each step ships with a side-by-side against today's picture, on the same places as your screenshots.

## Depth on healthy ground

All of it flat colour and hard edges, fixed to the planet so nothing crawls when the camera moves.

1. **Give the band in front of the fighters its ground back.** Once that ground is held by a rule fixed to the place, it no longer needs to be greyed toward one tone. This is the biggest single change to your first screenshot.
2. **Seams and a ground pattern.** Research's reason the ground reads flat: level ground is one tone, so nothing on it shrinks or squashes with distance, and the eye has nothing to read the angle from. The fix is a pattern of a fixed real size, in hard flat steps, per kind of land: patches of a second tone, stones, tufts, field lines. With it, the joints the ground would break along show faintly on unbroken ground: paving joints in a city, dry-earth polygons on plains, strata lines on rock, ripples on sand. Lines running away from you converge, and that is what tells you it's a floor and what angle you're seeing it from. **The pattern you see on healthy ground is the pattern it breaks along,** so a break never looks pasted on.
3. **Shade where things meet the ground.** Today only the fighters have it. Buildings and trees get a hard-edged dark foot, and by day a hard shadow across the ground. At night, lit windows throw pools of light on the pavement. A shadow that bends over a crater's rim shows the rim.
4. **City ground in more than one grey.** Road, pavement and kerb as three related tones in large shapes.
5. **Things of a known size.** Grass tufts, stones and kerbs carry on across the ground in front of the fighters, bigger toward you.

The crater colours in your screenshots are already Art's crater look of 1 November, lit and shaded walls round a floor: it is on in your copy. So the crater's own colours are not what's missing. What's missing is everything round it.

## The view from up high (for Camera)

**Why the ground goes.** The planet is drawn as a true globe, so the horizon sinks as you climb. The picture only reaches 15 degrees below level. Camera measured it: the last ground leaves the picture at about 8.5 to 10 body heights on the small planet you played, and about 14 to 15 on the standard one. The horizon is an angle, so zooming out or moving you up the frame doesn't bring it back. Only tipping the camera down does, or changing how the planet is drawn, and you've said to keep the world a true globe.

**Camera's plan, which I back:** a slow downward tilt that grows with your height and holds the horizon near the bottom of the picture, up to a cap. Near the ground there is no tilt, so ground fights look as they do today. It follows your height smoothly and never turns faster than about 4 degrees a second. One-player Pile-On gets it first. A split screen's halves stay level until each half can tilt separately.

| | Small planet | Standard planet |
| :--- | ---: | ---: |
| Ground leaves the picture today | about 8.5 to 10 body heights | about 14 to 15 |
| With a tilt capped at 12 degrees | about 24 | about 42 |
| With a tilt capped at 15 degrees | about 29 | about 53 |

**My picks on Camera's two dials:** hold the horizon at 0.85 of the picture's height, so the bottom 15% is ground, and start the cap at 15 degrees. You asked for subtle, and 15 is still a small tilt. Both go on a developer key and you choose from the game itself, as with the arrival dial.

**The honest limit.** A subtle tilt can't keep the ground all the way up. Holding the horizon at 50 body heights on the small planet would take a 25-degree tilt, which is not subtle. So there is a choice, and it's yours (pick 3):

- **Subtle only.** The tilt stops at 15 degrees. On the small planet the ground sinks out gradually past about 29 body heights, and above that it's sky.
- **The same tilt, allowed to go steeper at the very top.** Nothing changes low down: the tilt still grows slowly with your height, and it only gets past 15 degrees far up, where the ground would otherwise be gone. By Camera's sum, a cap of about 22 degrees holds the ground to about 48 body heights on the small planet, against 29, and to about 88 on the standard planet, against 53. Whether 22 degrees still reads as subtle is for your eye, so the cap goes on the developer key with three steps: 12, 15 and about 22. This is my pick.
- **A wider lens up high, as a later trial.** This was my idea, and Camera has now judged it: it works, but it buys only what about 7.5 degrees more tilt buys, and it costs more. Either the fighters shrink to about two thirds of their size, or the camera moves in to keep them and the background swells as the lens changes in flight. It is also about a day's more building. So Camera's advice is the tilt first and the lens later, if at all, and I agree.

**Why this belongs with the ground.** Camera tried a look-down shot in October and had to cut it back, because a flat brown ground filled half the frame. A view is only worth having if the ground has something to show. With seams, shadows and painted damage it does: from up high you look down on the crack webs, craters and scorch lines of the fight you just had.

Camera also offers a small steady tilt near the ground, 2 to 3 degrees, to show the top of the ground in everyday fights. I'd hold that until the new ground is in, then offer it as its own dial.

## Speed you can see (for VFX)

> there needs to be more stylized effects that sell high speed especially if the character is making movements too fast for the player to see.

**Why you saw none.** VFX read the code. In Pile-On every press goes to the pack's own lunge, and the effects made for the zip in a one-on-one never run. Your lunge gets a thin generic outline, not your pose, for less than a tenth of a second. A short lunge is over in a twentieth of a second.

The rule from the speed page still holds: speed belongs to the travel, and the meeting holds still. For moves faster than the eye, add this:

**A move too fast to see leaves a drawn record of where it went, and the record outlasts the move.**

VFX wrote three options that build on each other. **I back their pick, the second:**

- **Leave.** A burst where you took off, and solid copies of the pose you really had, strung along the path. They pop off back to front. They don't fade.
- **Cross.** A hard tapered tracer from where you left to where you are, pulled into you after you arrive. Your body is drawn stretched in flight, with hard speed lines running with you.
- **Land.** A sharp stop, a braced pose, and a small hard-edged burst at the contact for a couple of frames.

Your body is drawn on every frame. Everything sits behind the fighters, in your own colour. No full-screen effect, no marker.

Two things I'd add to their pick, and one I'd leave out:

- **Add the ground's answer at the two ends only:** dust and, once the new cracks are in, cracked ground where you kicked off and where you stopped. That ties the speed to the ground without filling the air.
- **Add a line for the enemy who is lunging at you.** VFX gives pack enemies nothing new, to avoid clutter, and that's right for the pack as a whole. But the one body whose blow is aimed at you is doing something to you, and you said in October that lunges should be "easier to spot when they're being used against you". One tracer at a time, starting with its wind-up. This is for VFX and Game Design to judge.
- **Leave out, for now,** the furrow torn along the whole path, the ring punched in the air and the kicked rubble. In Pile-On that is clutter.

**On the speed itself:** VFX says don't change it until you've judged it with the effects on, and I agree. If it's still too fast, the first lever is to make the shortest lunges last a little longer, so only the ones too short to see change.

Put it on a developer key: off, copies and tracer, the full pick. Then you choose by feel. Also worth one look, because it's already built and still switched off: lines trailing a fighter at top speed, your idea of 31 October.

## The course turns during the fight (for Game Design)

> the first screenshot shows that I've gone a full circle around the planet without altering course, I want to see the direction change during the fight.

**Why it never turned.** In the copy you played, nothing in Pile-On turned it. The pack never asked for a swing, a knocked-out enemy gave none, and the lean toward towns was switched off. A lap that closed on itself is what the rules produced. A one-on-one already swings 6 to 12 times a match.

**Where it stands on 17 December.** The swing in each rest is built and switched on for your copy. Its aim at a landmark (below), the tips and the lean are not built yet. Your own turn on the stick is dropped (your answer of 18 December).

Game Design ruled the same night, and I back the shape:

1. **A big swing in every rest between waves.** Seven a run, 45 to 135 degrees each, eased. It picks the size of turn that ends with a landmark in the picture behind the fight: one the run hasn't shown yet first, and a city before a town before a peak. The landmark then stays behind the fight for the whole next wave, so each wave gets a new backdrop. With no landmark in sight the swing still turns, and the world still wheels. You keep your place and your speed while it turns, so the ground under you stays the same, and the trail on the globe bends. No marker, no cut.
2. **A small tip inside a wave** when a heavy sends a body at a building off your line: 3 to 8 degrees.
3. **Your own turn** (hold LT, right stick up or down, while flying away from the fight), which always beats the rest swing. *Dropped on 18 December: you chose the right stick for attacks only.*

**The EP asked me one thing: is that enough for "during the fight"? I don't think so, and the test is your own screenshot.** A wave lasts most of a minute and a lap of the small planet takes about 16 seconds. So inside one wave you could still fly three laps on the same circle, unless you steer by hand. Two additions, both small enough not to muddy who is coming at you:

- **Every heavy that fells an enemy may tip the course,** not only one aimed at a building: 3 to 8 degrees, at least 3 seconds apart. Game Design ruled this on the 15th with one correction to my first version. The tip doesn't go toward where the body flew, because in Pile-On every enemy stands on your line and a send has no side. It goes toward the best town or city the run hasn't shown yet, among those within 60 degrees of straight behind the fight and never one you steered away from, so a wave's tips bring it into the picture and then move on to the next. So the course wanders because you are landing blows, though your blows don't choose the direction.
- **A slow lean while you travel.** Flying flat out with nobody in reach, the course leans toward the nearest town or land the run hasn't shown yet at the rate you called "fairly imperceptible" on 31 October, up to 15 degrees for one place. It never runs in the rests, never turns you back toward a place you steered away from, and your own turn beats it. Game Design ruled this in too.

**The tips are built before the lean** (Game Design, 17 December). The tips fire all wave long, whenever a heavy fells a body. The lean needs you flying flat out with nobody in reach, and in Pile-On the pack comes to you, so it will rarely run inside a wave.

**What "right" would be.** I had part of this wrong, and Game Design corrected it on 17 December. I wrote that over a run the course should cross most of the planet. It can't: the swing pivots on you, and in Pile-On the pack comes to you, so you hardly travel. Encounter measured a six-minute run staying within 1 to 4 of the globe's 20-degree patches, with the swing or without. What changes is the land behind the fight, which is what you asked to see. So the tests are:

- **The rests:** where a rest swing could end with a landmark in the picture, at least 4 in 5 do. Where one the run hasn't shown was on offer, at least 4 in 5 pick it. A run also shows at least one and a half times as many landmarks and biomes as the same run with the swing off.
- **Inside a wave:** how many waves end with something in view that they didn't start with. It is counted now and judged once the tips are in.
- **A lap, for the lean:** fly a full lap inside one wave, hands off the right stick, and the loop you end on is tilted at least 20 degrees from the one you started on.

And you never once ask "why did my fighter just turn?"

The first test asked that at least half of all rest swings bring something new. Encounter measured the swing as first built: 15 of 56 rest swings brought a new landmark into view, and one of the eight runs never showed any. The swing was aiming at ground not yet fought over, not at what the camera sees, which is why it now aims at the picture. The half was dropped because it judged the planet, not the swing: some rests have no landmark in sight at all. How many is reported, and if it is most of them, that goes back to Game Design and World before anything is tuned.

**"New" means not yet shown in this run** (Game Design, 17 December). The game keeps one list of the landmarks that have been in the picture behind the fight, or that you flew close by. The rest swing, the tips, the lean and the tests all read that list. It starts empty each run.

**One thing to watch when you play, and it is yours to call.** The rest swing gives a wave its backdrop, and the tips then turn the course toward the next town during that same wave. So a landmark may slide out of the picture sooner than you'd like. Game Design names this as its own risk. If you'd want the backdrop held longer, say so after you've played it.

Game Design also holds a bigger slow swing in the middle of a wave in reserve. I'd leave it there. A big turn while three bodies circle you works against being able to tell what's going on, which you asked for first.

**Your own turn on the stick: dropped.** You asked to see the course change, and you had never said yes to the right stick doing something other than attacking, a rule you set on 28 October. So I offered it only as a trial in your own copy (pick 4). On 18 December you answered: the right stick is for attacks only. Nothing is built for it, and where this section says your own turn beats a swing or the lean, that no longer applies.

**With two players** the course is shared. The rest swing is the same for both. A send by either of you tips it, so the tip stays small, and the lean only runs when you're flying the same way. It needs its own read with two players.

## What must hold

- The sim stays as it is for everything painted. Real shapes for the biggest blows are the one part that touches where feet stand, which is why they come last and with World. The course's swing is the swing the game already has, asked for by new causes.
- No dissolves, fades, slow wipes or blur. Things break, tip, pop off or catch up. Nothing melts.
- Nothing drawn over the fighters, and nothing in front that hides them.
- Every camera move eases.
- The world stays a true globe.
- It has to run in the browser build, with weaker settings there, not a different game.

## Four picks for you

1. **The ground:** A painted only, **B paint first and real pieces for the biggest blows later (my pick)**, or C carved?
2. **The course:** a big swing in each rest, a small tip when a heavy fells an enemy, and a slow lean while you travel. Right, too much, or too little?
3. **The view:** a subtle tilt only (ground to about 29 body heights on the small planet), **the same tilt allowed to go steeper at the very top, on a dial you set from the game (my pick)**, or also try a wider lens later?
4. **Steering with the right stick:** try it in your own copy, or leave the right stick for attacks only?

### Your answers (18 December)

**1. The ground: B, and a cheap hybrid with C if there is a sound one.**

> go with your recommendation, if there is an effective and reliable hybrid that can bring some of the qualities from C over while minimizing the extra costs that's better

So B goes ahead in its steps. The hybrid is a question for Research and Rendering, through the Executive Producer: which of C's qualities (ground whose outline is really broken, grooves you can see into from the side) can come earlier or cheaper than step 4, without the quiver's family of faults and without fighters' feet sinking into the picture. I don't have that answer and won't guess one here.

**2. The course: about right, and the lean with care.**

> the slow lean while traveling should be cautiously approached but this sounds about right

So the swing in each rest and the tips go ahead as ruled. The lean is already last in Game Design's order. I'd add one thing for them to rule: it stays off until you've played the swing and the tips, and is then switched on in your copy for you to judge by itself.

**3. The view: you want to see the options first.**

> I am really not experienced with this sort of thing so I'd like to see some approaches that best show off the landscape

So there is no pick yet. Camera, with Rendering, owes you the same few places shown each way, side by side: the subtle tilt, the steeper tilt at the very top at each setting of the dial, a wider lens, and any other approach Camera thinks shows the land better. After that, the dial in your copy, so you can judge it moving as well as still.

**4. The right stick: attacks only.**

> Right stick for attacks only, perhaps clicking the right or left sticks could cycle through targeting enemies, or target the nearest enemy, or toggle auto targeting, or all three with clicking both sticks at the same time. this would require xbox or playstation controller but if we have robust control scheme settings this sort of thing could be approached reasonably well.

So your own turn on the stick is dropped. The stick clicks for targeting go to Controls, to lay out for you to try, with the same choices reachable from the control settings on a keyboard.

You said more in the same answer, and it reaches past this page:

> the thing is I want to keep my fighting game distinct from franchises like [four 3D fighting series, named] where there are horizontal attacks and vertical attacks that come with dodging side to side. I don't necessarily want the fighter's side to side movement to become part of the tactics, though if it feels too restrictive I might loosen my stance against this. I dont want side stepping to dictate the direction of a fight, the fight philosophy should depict the fighters as either heading straight at their opponent or tactically retreating, with changes in direction largely determined by knockbacks and other emergent incidental opportunities. early in this game's development I wanted some win conditions based on destroying buildings or determining a fighter's AI by proximity to cities, I think at this stage I want to abandon that concept and focus on more balanced, straight-forward fights. different events on stages encountered in the campaign mode, however, could unlock opportunities for players to seek out specific buildings to demolish. lets circle back to this in the future.

That is direction for the whole game, so it has gone to the Executive Producer word for word, to record and to route. Here is how I read it for this page, for Game Design to confirm:

- The course turns because of the fight (the tips follow your blows) or between waves (the rest swing). It never turns because a fighter stepped sideways.
- The towns that the swing, the tips and the lean aim at are a backdrop to look at. They are not a goal, they don't decide who wins, and no fighter behaves differently for being near one.
- Seeking out a particular building to bring down is held for campaign events, and you said to come back to it later.

## Notes for the builders (Orb can skip this)

- **Limits, from Rendering.** No tessellation, geometry or compute stages. Available and already used: table reads at the corners, instancing, number tables we filter ourselves. Drawing into a table is possible but the number format isn't guaranteed in the browser. Only 256 corner-stage constants are guaranteed and the bowls already use 32, so new damage data goes in tables.
- **Order and reasons:** Research's survey, `docs/research/ground-damage-techniques-2026-12-16.md`. Ruled out there: the engine's decal nodes, compute, parallax occlusion, a physical stress simulation.
- **Step 1.** Procedural cracks in the tile ground's own shader, drawn in each store record's frame, styled from `data/biomes/craters.json` and scaled by energy. Integer hashes, never the sim's random stream. A minimum width that grows in place. Growth by the clock the bowls already open by. Seams are the same patterns at rest.
- **Step 3.** One planet-keyed damage map near the fight, written on the processor when a record arrives, rebuilt from the store after a rollback.
- **Step 4.** Tiles split one or two levels finer round tier 3 and 4 marks, every level giving the same shape. Only after the quiver is fixed, and only with the copy of the ground that feet and props follow carrying the same shape (or the sim's own crater profile, which moves the golden: World's call).
- **Open questions from Research:** may a crack's edge be softened over one pixel so thin lines don't crawl (Art); what the per-pixel bowl loop costs on the Deck and in the browser (Performance); whether terraces and central rises go into the sim's profile (World); whether cracks that run toward the camera after a swing are acceptable (Art, VFX); who feeds each crater's material (World, or the renderer reads the ground's look at the centre).
- **The foreground hold.** Fixed to the place (Rendering's second fix). Once it is, the pull toward one tone can come down.
- **Lens.** Not in this build. Camera's read: a wider lens up high buys what about 7.5 degrees more tilt buys, with the fighters at 0.65 of their size, or a swell of the background while the lens changes if the camera moves in to keep them. A later trial at most. The tilt's cap is the lever: `HT_CAP` on a developer key.
- **Checks owed before any of it is on:** the side-by-side on Orb's places; the team's standing gates on any change to the picture, read again with the course swinging; a frame-time read on the desktop and browser builds.
