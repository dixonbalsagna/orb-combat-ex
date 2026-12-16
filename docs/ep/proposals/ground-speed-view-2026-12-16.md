# The ground, the speed, the view and the course

From your stand-in, written the night of 15 December for your check-in on the 16th. It answers your playtest of copy 355e8646, and it is built on four reads the team wrote the same night: Rendering on the crater and the ground, Camera on the view from height, VFX on speed effects, and Game Design on the course. Everything here is on paper. Nothing was run tonight. Numbers marked "measured" are the team's; the rest are arithmetic or my guess, and say so.

## The short version

1. **The ground: paint the damage, and break the crust into pieces.** Cracks, fault lines and burns are painted per pixel from a damage map fixed to the planet. On top, near the fight, damaged ground carries real pieces: slabs and clods that tip, sink and lift. That is my pick of three ways, and it answers both of your questions: yes to dynamic texturing, and yes to a kind of tessellation.
2. **Healthy ground shows faint seams, and those seams are where it breaks.** Together with un-greying the band in front of the fighters, that gives the ground its depth and tells you the camera's angle.
3. **Flying up, the camera tips down a little to keep the ground.** A subtle tilt keeps ground in the picture about five times as high as today. To go higher there is a second lever to try: a wider lens up high.
4. **A move too fast to see leaves a drawn record of itself.** You saw no after-images because in Pile-On your lunge has almost none. VFX's pick, which I back: solid copies of your real pose along the path, a hard tracer, a stretched body in flight, and a sharp stop.
5. **The course turns four ways:** a big swing in each rest between waves, a small tip with each heavy send, a slow lean while you travel so a lap never closes, and your own turn on the stick as a trial.

Four picks for you are at the end.

## What you said

> the terrain geometry seems to shake and quiver while my character moves and the camera angle changes. I can also see cracked ground textures morphing and stretching in unintended and undesirable ways, ground textures should be more dynamic and the cracked ground system needs a full overhaul

> can dynamic texturing create the illusion of cracks, fault lines, damaged ground, and more? would some form of tessellation be an effective, efficient and emergent method that we could combine with destructibility?

> all three screenshots illustrate the flat, grey texture of the ground. its hard to tell if the camera is intersecting the ground or what the angle really is, it just looks flat and depthless even in motion.

> when I fly straight up the ground disappears too quickly, and I don't get to admire a view from up high.

Earlier, on the same subjects: "pavement should crack and shatter differently from dirt" (October). Recorded from you in September, not as quotes: destruction must be impressive, with cracked and split ground; craters are round bowls with raised rims, not slots through the ground. In October you picked, for the world reacting as power rises: rubble floating upward, and ground cracks spreading where a fighter stands.

## What's wrong today

This is Rendering's read of the code. A test run to confirm the order of the causes is still owed.

- **Why the crater quivers.** So that nothing in front of the fighters hides the fight, the game presses all the ground in front of them down below the camera's line of sight. Your crater was in front. That line starts at the camera, so:
  - every camera shake, and a heavy blow shakes it, moves the pressed ground up and down;
  - the line is measured again at points that travel with the camera, so a still crater comes out a little different on most moving frames.
- **Why the strips stretch.** The pale strips are the crater's rim colour. The colour stays on the same corners of the ground while the ground under it is pressed flat, so the strip bends and stretches as the line moves.
- **Why the ground is flat grey.** That same band in front of the fighters is lit flatter the more it is pressed, and pulled more than half way toward a single tone. Rendering calls it most of the grey in your screenshots. The rest: an almost even grey for city ground, no shading where things meet the ground beyond the fighters' own shadows, and no fine detail.

The rule that fixes all three:

**The ground's shape and marks depend only on the place and on what was done to it. Never on the camera.** Ground in front of the fight still has to stay out of the way, but by a rule fixed to the place.

Rendering has three small fixes for the bug itself, each behind its own switch: take the shake out of the ground, fix the measuring points to the planet, and colour the ground as it is actually drawn. Those come first and don't wait for anything below.

## Three ways to build the ground

| | **A. Painted damage** | **B. Paint plus a broken crust** (my pick) | **C. Carved ground** |
| :--- | :--- | :--- | :--- |
| **What it is** | A damage map fixed to the planet. Cracks, fault lines, burns and bare earth are painted onto the ground from it, per pixel | A, and on top of it, where the ground near the fight is damaged, real pieces: slabs and clods lying on the ground that tip, sink and lift. Finer ground under fresh damage, so bowls have a true shape | The game re-cuts the ground finely wherever it's damaged and carves real grooves into it |
| **What you'd see** | Crisp cracks that stay put and grow outward from a blow. Good from above and from afar. From the side and close, still flat: paint has no height | Heaved slabs round a crater, dark gaps between them, the ground's own skyline broken. It reads from the side, which is our view | The most lifelike holes and grooves |
| **Cost to build** (my guess) | Small. Rendering calls it today's crack pattern done properly, with no new shapes to draw | Medium. Rendering and VFX, a sheet of looks from Art, a table of materials from World | Large, and it keeps costing |
| **Cost to run** | Lowest | Moderate, and only near damage. Unmeasured | Highest, in bursts, on the processor |
| **In the browser** | Fine. A coarser map on weak machines | Works with what the browser has. Weak machines get fewer, bigger pieces in a smaller circle, and paint beyond | Worst. The ground already costs a measured 4.6 thousandths of a second every frame there, and re-cutting adds bursts on top. It would fall back to A |
| **Risk** | It doesn't fix "depthless" | Clutter, and pieces hiding feet: see below | Your quiver is this family of fault. More re-cutting means more chances of it |

### Your two questions

**Can dynamic texturing create the illusion of cracks, fault lines and damaged ground?** Yes. Rendering says it fits our limits: cracks, fault lines and damage drawn per pixel from a damage field fixed to the planet, so they never travel with the camera. It should do all of that work wherever you look down on the ground or see it from afar. Close up and from the side it can't do it alone, because a painted crack has no height.

**Would some form of tessellation work, combined with destructibility?** Yes, but not the kind a graphics card does by itself: the browser build doesn't have that. Ours comes in two parts. The ground is split finer in advance just around fresh damage, so a crater has real shape. And the crust is cut in advance into the pieces it will break into.

### Why B

- **It's emergent, as you asked.** Nobody draws a crack. The paint puts a crack wherever the recorded damage says the ground split, and the pieces lift wherever it was hit hard enough. Two craters that overlap jam their pieces into a ridge. A beam's groove drops a row of pieces and leaves a fault line. A knockback slide ploughs a trench of tipped slabs.
- **It can't quiver or stretch.** A piece is rigid and fixed to the planet. Where it sits depends on the place and the damage, and nothing else.
- **It suits the look you chose.** The game is flat-shaded hard planes. A tipped slab is exactly that, and it catches the light differently from its neighbours.
- **It breaks by material.** Your "pavement should crack and shatter differently from dirt" becomes a table: big square slabs for pavement, uneven clods for earth, long shards for rock, floes for ice. Sand has no pieces: it slumps, and a beam glazes it.
- **It gives your power-up picks a body.** Rubble floating upward is pieces lifting off the ground round a fighter who is powering up. Cracks spreading where they stand is a ring of pieces tipping outward.
- **The sim doesn't change.** Paint and pieces are ways of drawing the damage the game already records. They read it and never write it, so replays, rollbacks and two PCs all agree.

**The feet rule.** Pieces never hide the fight. In front of the fighters they lie low, under ankle height. Behind the fighters they may heave up to the knee or higher. And they are few and bold, so Pile-On doesn't fill with rubble: only real damage makes them, and old damage settles flat into paint.

### How it arrives, in steps you can see

| Step | What you'd see | Size |
| :--- | :--- | :--- |
| 0 | The crater stops quivering and its rim stops stretching (Rendering's three fixes) | Small |
| 1 | **Depth on healthy ground** (next section). Every screenshot you sent changes | Small |
| 2 | **Painted damage** replaces today's crack pattern: cracks and fault lines fixed to the planet, growing out from a blow by the tip advancing, never by fading in | Small to medium |
| 3 | **Pieces on pavement**, in the city, near the fight. Craters with true shape, ringed with heaved slabs | Medium |
| 4 | Earth, rock and ice get their own pieces. Fault lines from beams, trenches from slides, pieces lifting in a power-up | Medium |

Each step ships with a side-by-side against today's picture, on the same places as your screenshots.

## Depth on healthy ground

All of it flat colour and hard edges, fixed to the planet so nothing crawls when the camera moves.

1. **Give the band in front of the fighters its ground back.** Once that ground is held by a rule fixed to the place, it no longer needs to be greyed toward one tone. This is the biggest single change to your first screenshot.
2. **Seams.** The joints the ground would break along show faintly on unbroken ground: paving joints in a city, dry-earth polygons on plains, strata lines on rock, ripples on sand. Lines running away from you converge, and that is what tells you it's a floor and what angle you're seeing it from. **The pattern you see on healthy ground is the pattern it breaks along,** so a break never looks pasted on.
3. **Shade where things meet the ground.** Today only the fighters have it. Buildings and trees get a hard-edged dark foot, and by day a hard shadow across the ground. At night, lit windows throw pools of light on the pavement. A shadow that bends over a crater's rim shows the rim.
4. **City ground in more than one grey.** Road, pavement and kerb as three related tones in large shapes.
5. **Things of a known size.** Grass tufts, stones and kerbs carry on across the ground in front of the fighters, bigger toward you.

Art wrote a crater look on 1 November that belongs with step 1 and is still switched off: a crater drawn as lit and shaded walls round a floor, where today the whole hole is one colour.

## The view from up high (for Camera)

**Why the ground goes.** The planet is drawn as a true globe, so the horizon sinks as you climb. The picture only reaches 15 degrees below level. By Camera's arithmetic the last ground leaves the picture at about 4.5 body heights on the small planet you played, and about 10 on the standard one. The horizon is an angle, so zooming out or moving you up the frame doesn't bring it back. Only tipping the camera down does, or changing how the planet is drawn, and you've said to keep the world a true globe.

**Camera's plan, which I back:** a slow downward tilt that grows with your height and holds the horizon near the bottom of the picture, up to a cap. Near the ground there is no tilt, so ground fights look as they do today. It follows your height smoothly and never turns faster than about 4 degrees a second. One-player Pile-On gets it first. A split screen's halves stay level until each half can tilt separately.

| | Small planet | Standard planet |
| :--- | ---: | ---: |
| Ground leaves the picture today | about 4.5 body heights | about 10 |
| With a tilt capped at 12 degrees | about 20 | about 38 |
| With a tilt capped at 15 degrees | about 25 | about 49 |

**My picks on Camera's two dials:** hold the horizon at 0.85 of the picture's height, so the bottom 15% is ground, and cap the tilt at 15 degrees. You asked for subtle, and 15 is still a small tilt. Better still, both go on a developer key and you choose from the game itself, as with the arrival dial.

**The honest limit.** A subtle tilt can't keep the ground all the way up. Holding the horizon at 50 body heights on the small planet would take a 30-degree tilt, which is not subtle. So there is a choice, and it's yours (pick 3):

- **Subtle only.** The ground sinks out gradually past about 25 body heights, and above that it's sky.
- **Subtle, plus a wider lens up high.** This is my idea and Camera hasn't judged it. High up, nothing is near enough to look bent by a wide lens, and a wide lens shows more below you and makes the planet's curve stronger. By my arithmetic it could carry the ground to about 40 body heights on the small planet. In October you noticed that zooming out toward the full globe "could give an illusion of extra scale to the fighter's speed and altitude". This is that idea, done with the lens.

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

- **Add the ground's answer at the two ends only:** dust and, once the pieces exist, cracked slabs where you kicked off and where you stopped. That ties the speed to the ground without filling the air.
- **Add a line for the enemy who is lunging at you.** VFX gives pack enemies nothing new, to avoid clutter, and that's right for the pack as a whole. But the one body whose blow is aimed at you is doing something to you, and you said in October that lunges should be "easier to spot when they're being used against you". One tracer at a time, starting with its wind-up. This is for VFX and Game Design to judge.
- **Leave out, for now,** the furrow torn along the whole path, the ring punched in the air and the kicked rubble. In Pile-On that is clutter.

**On the speed itself:** VFX says don't change it until you've judged it with the effects on, and I agree. If it's still too fast, the first lever is to make the shortest lunges last a little longer, so only the ones too short to see change.

Put it on a developer key: off, copies and tracer, the full pick. Then you choose by feel. Also worth one look, because it's already built and still switched off: lines trailing a fighter at top speed, your idea of 31 October.

## The course turns during the fight (for Game Design)

> the first screenshot shows that I've gone a full circle around the planet without altering course, I want to see the direction change during the fight.

**Why it never turned.** In Pile-On nothing turns it. The pack never asks for a swing, a knocked-out enemy gives none, and the lean toward towns was switched off. A lap that closes on itself is what the rules produce today. A one-on-one already swings 6 to 12 times a match.

Game Design ruled the same night, and I back the shape:

1. **A big swing in every rest between waves.** Seven a run, 45 to 135 degrees each, eased, toward new ground worth seeing. You keep your place and your speed while the world wheels round you, and the trail on the globe bends. No marker, no cut.
2. **A small tip inside a wave** when a heavy sends a body at a building off your line: 3 to 8 degrees.
3. **Your own turn** (hold LT, right stick up or down, while flying away from the fight), which always beats the rest swing.

**The EP asked me one thing: is that enough for "during the fight"? I don't think so, and the test is your own screenshot.** A wave lasts most of a minute and a lap of the small planet takes about 16 seconds. So inside one wave you could still fly three laps on the same circle, unless you steer by hand. Two additions, both small enough not to muddy who is coming at you:

- **Every heavy send tips the course,** not only one aimed at a building: a few degrees toward where the body flew. In Pile-On you land dozens a run, so the course wanders because of you. Recorded from you on 2 October: tilting the stick during a fight should choose which way an opponent is launched. Put together, you steer the planet with your fists.
- **A slow lean while you travel.** Flying flat out with nobody in reach, the course leans toward the nearest town or new ground at the rate you called "fairly imperceptible" on 31 October. It never turns you back toward a place you steered away from, and your own turn beats it.

**What "right" would be:** fly a full lap inside one wave, hands off the right stick, and the red line on the globe ends at least 20 degrees from where it began. Over a run it has crossed most of the planet. And you never once ask "why did my fighter just turn?"

Game Design also holds a bigger slow swing in the middle of a wave in reserve. I'd leave it there. A big turn while three bodies circle you works against being able to tell what's going on, which you asked for first.

**Your own turn on the stick.** You asked to see the course change. You haven't said yes to the right stick doing something other than attacking, and that is a rule you set on 28 October. So I'd build it as a trial in your own copy, off everywhere else, and ask you after you've flown with it (pick 4).

**With two players** the course is shared. The rest swing is the same for both. A send by either of you tips it, so the tip stays small, and the lean only runs when you're flying the same way. It needs its own read with two players.

## What must hold

- The sim stays as it is. Everything about the ground is drawing only. The course's swing is the swing the game already has, asked for by new causes.
- No dissolves, fades, slow wipes or blur. Things break, tip, pop off or catch up. Nothing melts.
- Nothing drawn over the fighters, and nothing in front that hides them.
- Every camera move eases.
- The world stays a true globe.
- It has to run in the browser build, with weaker settings there, not a different game.

## Four picks for you

1. **The ground:** A painted only, **B paint plus a broken crust (my pick)**, or C carved?
2. **The course:** a big swing in each rest, a tip with each heavy send, and a slow lean while you travel. Right, too much, or too little?
3. **The view:** a subtle tilt only (ground to about 25 body heights on the small planet), or **the tilt plus a wider lens up high, if Camera finds it works (my pick to try)**?
4. **Steering with the right stick:** try it in your own copy, or leave the right stick for attacks only?

## Notes for the builders (Orb can skip this)

- **Limits, from Rendering.** No tessellation, geometry or compute stages. Available and already used: table reads at the corners, instancing, number tables we filter ourselves. Drawing into a table is possible but the number format isn't guaranteed in the browser. Only 256 corner-stage constants are guaranteed and the bowls already use 32, so new damage data goes in tables.
- **Paint.** One planet-keyed damage map near the fight: distance to the nearest crack line, depth, burn, bare earth. Rebuilt from the store's records when they change, not per frame. Crack growth is a threshold on stored distance. Seams are the same lattice at rest.
- **Pieces.** Meshes of their own, not ground geometry (Rendering's advice; VFX's crack meshes are the starting point). Instances on a lattice fixed to the planet, spawned only where recorded damage passes a size. Each reads the damage once at its centre and moves rigidly. Pattern from a hash of the place, never the sim's random stream. Opening motion by the record's age, as bowls open today.
- **Shape.** Today's finest ground cell is 32 units, so nothing narrower than about 64 can be shape. Tiles split finer only round fresh damage.
- **The foreground hold.** Fixed to the place (Rendering's second fix). Once it is, the pull toward one tone can come down.
- **Lens.** If Camera tries the wider lens, the fighters' size is kept by moving the camera closer, and it only widens where nothing stands near the camera.
- **Checks owed before any of it is on:** the side-by-side on Orb's places; the team's standing gates on any change to the picture, read again with the course swinging; a frame-time read on the desktop and browser builds.
