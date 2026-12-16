# The ground, the speed, the view and the course

From your stand-in, written the night of 15 December for your check-in on the 16th. It answers your playtest of copy 355e8646. Everything here is on paper: nothing was run tonight, and no number below has been measured. Where I'm guessing, it says so.

## The short version

1. **The ground: build it out of pieces.** Cut the ground near the fight, in advance, into the slabs and clods it would break into, each one fixed to the planet. Damage tips, sinks and lifts whole pieces. The gaps between them are the cracks. Further off, the same damage is painted on. That is my recommendation of three ways, and it answers both of your questions: yes to dynamic texturing for the far ground, yes to a kind of tessellation for the near ground.
2. **Healthy ground shows faint seams, and those seams are where it breaks.** That one pattern gives the flat grey ground its depth and tells you the camera's angle.
3. **Flying up, the camera cranes.** It tips down and lets you rise in the picture, so the ground stays in view about three times as high as today and you see the planet's curve before the ground goes.
4. **A move too fast to see leaves a drawn record of itself.** A zip leaves a hard-edged figure where it started, a solid line along the path it took, and a held pose where it lands.
5. **The course turns as you fight, from three things you do or can see coming:** where you send people, where the next wave comes from, and a slow lean toward the nearest town while you travel. A lap should never close on itself.

Three picks for you are at the end.

## What you said

> the terrain geometry seems to shake and quiver while my character moves and the camera angle changes. I can also see cracked ground textures morphing and stretching in unintended and undesirable ways, ground textures should be more dynamic and the cracked ground system needs a full overhaul

> can dynamic texturing create the illusion of cracks, fault lines, damaged ground, and more? would some form of tessellation be an effective, efficient and emergent method that we could combine with destructibility?

> all three screenshots illustrate the flat, grey texture of the ground. its hard to tell if the camera is intersecting the ground or what the angle really is, it just looks flat and depthless even in motion.

> when I fly straight up the ground disappears too quickly, and I don't get to admire a view from up high.

Earlier, on the same subjects: "pavement should crack and shatter differently from dirt" (October). Recorded from you in September, not as quotes: destruction must be impressive, with cracked and split ground; craters are round bowls with raised rims, not slots through the ground. In October you picked, for the world reacting as power rises: rubble floating upward, and ground cracks spreading where a fighter stands.

## What's wrong today

This is my reading of the game's own notes. Rendering is finding the real causes and may correct me.

- **Why the ground is flat grey.** Healthy ground is one flat tone per kind of land, and the ground between you and the fighters is deliberately painted in a single tone. Nothing on it is fixed in place: no lines running away from you, nothing of a known size getting smaller with distance. Those are the things an eye uses to read a floor. Without them a slope toward the camera looks like a grey wall, which is your first screenshot.
- **Why cracks stretch.** A crack today is a thin ribbon laid on top of the ground, and the game makes it wider on screen so it doesn't vanish when seen edge-on. Edge-on is how this game sees the ground most of the time. So its width depends on the camera, and it stretches when the camera moves.
- **Why the crater quivers.** I think the crater's shape is worked out again from a different set of points as the camera and your fighter move, so the same hole comes out slightly different each time. That is a guess.

All three come from one mistake: the ground's look depends on where the camera is. The rule that fixes them:

**The ground's shape and marks depend only on the place and on what was done to it. Never on the camera, never on where a fighter stands.**

## Three ways to build the ground

| | **A. Painted damage** | **B. Broken pieces** (my pick) | **C. Carved ground** |
| :--- | :--- | :--- | :--- |
| **What it is** | A damage map fixed to the planet. Cracks, burns and bare earth are painted onto the ground from it | The ground near the fight is cut in advance into pieces. Damage moves whole pieces. A's paint covers everything further off | The game re-cuts the ground finely wherever it's damaged and carves real grooves into it |
| **What you'd see** | Crisp cracks that stay put and grow outward from a blow. Good from above. From the side, still flat: paint on a floor seen edge-on nearly disappears | Slabs tipped and heaved, dark gaps between them, a crater ringed with lifted pieces, the skyline of the ground itself broken. Reads from the side, which is our view | The most lifelike holes and grooves |
| **Cost to build** (my guess) | Small. Rendering, one or two rounds of work | Medium. Rendering three or four rounds, a sheet of looks from Art, a table of materials from World, a timing read from Performance | Large, and it keeps costing: the fine re-cutting is the kind of work that already causes the hitch when a city block falls |
| **Cost to run** (unmeasured) | Lowest | Moderate. More triangles near the fight, no extra work per frame for the processor | Highest, on the processor, in bursts |
| **In the browser** | Fine. A coarser map on weak machines | Works: it needs nothing the browser lacks. Weak machines get bigger pieces in a smaller circle round the fight, and paint beyond | Worst. The browser runs our code on one thread, so the bursts would show as stutter. It would fall back to A |
| **Risk** | It doesn't fix "depthless" | The fighters' feet: see below | The quiver you reported is this kind of fault. More re-cutting means more chances of it |

### Your two questions

**Can dynamic texturing create the illusion of cracks, fault lines and damaged ground?** Yes, wherever you look down on the ground or see it from far off, and it should do all of that work there. Seen from the side and close, it can't do it alone, because a painted crack has no height. Today's stretching is what happens when paint is forced to stand in for shape.

**Would some form of tessellation work, combined with destructibility?** Yes, but not the kind a graphics card does by itself. The browser build can't use that. Ours would be the ground cut up in advance into the pieces it will break into. That is B.

### Why B

- **It's emergent, as you asked.** Nobody draws a crack. A crack is wherever damage pulled two pieces apart. Two craters that overlap jam their pieces into a ridge between them. A beam's groove drops a row of pieces and leaves a fault line. A knockback slide ploughs a trench of tipped slabs.
- **It can't quiver or stretch.** A piece is rigid and fixed to the planet. Where it sits depends on the place and the damage, and nothing else.
- **It suits the look you chose.** The game is flat-shaded hard planes. A tipped slab is exactly that, and it catches the light differently from its neighbours.
- **It breaks by material.** Your "pavement should crack and shatter differently from dirt" becomes a table: big square slabs for pavement, uneven clods for earth, long shards for rock, floes for ice. Sand has no pieces: it slumps, and a beam glazes it.
- **It gives your power-up picks a body.** Rubble floating upward is pieces lifting off the ground round a fighter who is powering up. Cracks spreading where they stand is a ring of pieces tipping outward.
- **The sim doesn't change.** The pieces are a way of drawing the damage the game already records. They read it and never write it, so replays, rollbacks and two PCs all agree.

**The feet rule.** The game knows one exact height line where the fighters stand. Pieces along that line must pass through it exactly, so nobody floats above a slab or sinks into one. That is the hardest part of B and Rendering's first thing to prove.

### How it arrives, in steps you can see

| Step | What you'd see | Size |
| :--- | :--- | :--- |
| 0 | The crater stops quivering (the bug, already with Rendering) | Small |
| 1 | **Depth on healthy ground**: seams, tone steps, shadows (next section). Every screenshot you sent changes | Small |
| 2 | **Painted damage** replaces today's crack ribbons. Nothing stretches. Cracks grow out from a blow by the tip advancing, never by fading in | Small to medium |
| 3 | **Pieces on pavement**, in the city, near the fight. Craters ringed with heaved slabs | Medium |
| 4 | Earth, rock and ice get their own pieces. Fault lines from beams, trenches from slides, pieces lifting in a power-up | Medium |

Each step ships with a side-by-side against today's picture, on the same three places as your screenshots.

## Depth on healthy ground

Four things, all flat colour and hard edges, all fixed to the planet so nothing crawls when the camera moves.

1. **Seams.** The pieces' joints show faintly on unbroken ground: paving joints in a city, dry-earth polygons on plains, strata lines on rock, ripples on sand. Lines running away from you converge, and that is what tells you it's a floor and what angle you're seeing it from. **The pattern you see on healthy ground is the pattern it breaks along,** so the break never looks pasted on.
2. **Tone steps by distance.** Three hard steps: the ground nearest the camera a little darker and warmer, the far ground paler and cooler. No gradient.
3. **Shadows on the ground.** Buildings and trees throw hard-edged shadows across it by day. At night, lit windows throw pools of light on the pavement. A shadow that bends over a crater's rim shows the rim.
4. **Things of a known size.** Grass tufts, stones and kerbs carry on across the ground in front of the fighters, getting bigger toward you, so the grey wedge at the bottom of your first screenshot reads as ground coming toward the camera.

Art wrote a crater look on 1 November that belongs here and, as far as I can tell, isn't switched on in your copy: a crater drawn as lit and shaded walls round a floor, where today the whole hole is one colour. It should come in with step 1.

## The view from up high (for Camera)

**Today:** above about 20 body heights there is only sky in the picture. Camera measured that on your match of 14 December.

**The direction: the camera cranes as you climb.**

- **It tips down, a little at a time, by how high you are.** It's tied to height and not to time, so hovering holds the view still and coming down undoes it.
- **You rise in the picture.** Near the ground you sit low in the frame. High up you sit in the upper third, with the land spread out under you.
- **It pulls back gently,** and the planet stays a true globe, so the horizon turns into a curve. In October you noticed that zooming out toward the full globe "could give an illusion of extra scale to the fighter's speed and altitude". This is that.
- **Always eased.** No snap at any height, and no change in the middle of a brawl: with an enemy in reach, the fight's framing wins. The view is for the climb and for travel.

**What "right" would be** (first values, for Camera to correct):

- Fly straight up flat out, and the ground stays in the picture to at least 60 body heights, three times today's.
- Before the ground goes, you've seen the planet's curve.
- Your fighter is never drawn smaller than Camera's smallest allowed size, and your target is never off the picture.

**Why this belongs with the ground.** Camera tried a look-down shot in October and had to cut it back, because a flat brown ground filled half the frame. A view is only worth having if the ground has something to show. With seams, shadows and painted damage it does: from high up you look down on the crack webs, the craters and the scorch lines of the fight you just had.

## Speed you can see (for VFX)

> there needs to be more stylized effects that sell high speed especially if the character is making movements too fast for the player to see.

The rule from the speed page still holds: speed belongs to the travel, and the meeting holds still. For moves faster than the eye, add this:

**A move too fast to see leaves a drawn record of where it went, and the record outlasts the move.**

A zip has three beats, and each gets one hard-edged mark:

1. **Leave.** A flat cut-out of the fighter stays where they started, in their own colour, in the pose they left in. It doesn't fade: it is cut away from back to front over a few frames. The ground answers: dust kicked back, and once the pieces exist, the slabs under their feet crack.
2. **Cross.** A solid tapering line along the path they really took, drawn at full length at once. It ends by its tail catching up with its head, not by fading. Two or three more cut-outs stand along it in mid-stride poses. Under a low path, a wake: flattened grass, a line of dust, spray over water.
3. **Land.** The blow lands on a held pose, with a smear on the striking limb for a frame or two, and the speed lines point at the contact.

Three rules round it:

- **Nothing is drawn over a fighter.** Every mark is behind them and on their own path.
- **An enemy's zip at you shows its line before the blow lands.** You said in October that lunges should be "easier to spot when they're being used against you". The start mark appears with the wind-up.
- **Fewer and bolder beats many and faint.** The game already draws some after-images. You saw none, so whatever is there is too thin, too brief or switched off in Pile-On. VFX should find out which before building anything.

One thing to try that already exists: lines trailing a fighter at top speed, your idea of 31 October, built on 1 November and still off by default.

It would help to put these on a developer key as the arrival dial was: off, line only, line and figures, all three with the wake. Then you pick by feel.

## The course turns during the fight (for Game Design)

> the first screenshot shows that I've gone a full circle around the planet without altering course, I want to see the direction change during the fight.

**Why it never turned.** In Pile-On every enemy stands on your line, so nothing pulls it sideways. Knocked-out enemies were ruled to give no swing. And while you hold a direction at top speed, the only turn allowed is the nudge toward landmarks you asked for on 31 October, which is small by design and does nothing when no landmark lies almost dead ahead. So a lap that closes on itself is what the rules produce today.

I read your words as asking the game to do this, during the fight, more than asking for a steering control. So the fight should swing by itself, from three causes, each one something you did or can see coming:

1. **Where you send them.** Each heavy that sends an enemy flying tips the course a few degrees toward where the body went. This was designed in October (3 to 8 degrees a blow) and never built. In Pile-On you land dozens of heavies a run, so the course wanders, and it wanders because of you. Recorded from you on 2 October: tilting the stick during a fight should choose which way an opponent is launched. Put together, you steer the planet with your fists.
2. **Where the next wave comes from.** Each new wave arrives from a different side, and the course swings round to face it during the breath between waves: one big, eased swing, at a moment when nobody is in reach to be misread. The small globe can show where they're coming from before they arrive.
3. **A lean toward the nearest town while you travel.** It's that same nudge, with wider limits in Pile-On: it may look further to each side and turn further for one place, at the same gentle rate you called "fairly imperceptible". Your stick still means what it meant, and it still never turns you back toward a place you steered away from.

**What "right" would be:** fly a full lap and the red line on the globe ends at least 20 degrees from where it began. Over a whole run the line has crossed most of the planet. And you never once ask "why did my fighter just turn?"

**With two players** the course is shared. A send by either of you tips it, the wave swing is the same for both, and the lean only runs when you're flying the same way. One player's blows must never whip the other's view round, so the per-blow tip stays small. This needs a read with two players before it's trusted.

**Steering it yourself** (hold LT, right stick, while flying away from the fight) stays on the table as Game Design wrote it. I'd build the three causes above first, because they break none of your rules and need no new control. Then I'd put the stick turn in your own copy as a trial, so you can judge whether you still want it once the course already moves.

## What must hold

- The sim stays as it is. Everything here about the ground is drawing only. The course's swing is the swing the game already has, asked for by new causes.
- No dissolves, fades, slow wipes or blur. Things break, tip, are cut away or catch up. Nothing melts.
- Nothing drawn over the fighters.
- Every camera move eases.
- The world stays a true globe.
- It has to run in the browser build, with weaker settings there, not a different game.

## Three picks for you

1. **The ground:** A painted, **B broken pieces with paint beyond (my pick)**, or C carved?
2. **The course:** are those three causes the right ones (your sends, the next wave, a lean toward towns)? And do you still want to try steering it with the stick afterwards?
3. **The view:** should the ground stay in the picture until you can see the planet's curve (my pick), or go sooner so the sky feels bigger?

## Notes for the builders (Orb can skip this)

- **Pieces.** A patch cut in advance, each piece's corners carrying its own centre. The piece reads the recorded damage once, at its centre, and moves rigidly: height from the damage, tilt from its slope, a drop of skirt for the gap's wall. The graphics card does this from the tables the ground already uses, so there is no re-meshing. Pattern by a hash of the place, never the sim's random stream. Opening motion by the record's age, as the crater bowls open today.
- **Paint.** One planet-keyed map per tile near the fight: distance to the nearest crack line, depth, burn, bare earth. Built from the store's records when they change, not per frame. Crack growth is a threshold on stored distance.
- **Feet rule.** The row of pieces on the fighters' plane takes its edge heights from the sim's line at the piece's two corners there.
- **Research** is surveying techniques through the EP. Findings that would change the pick: the cost of reading tables per corner on weak graphics chips and in the browser; whether many small instances or one cut patch is cheaper; what number formats the browser's tables can hold.
- **Checks owed before any of it is on:** the side-by-side on Orb's three places; the team's standing gates on any change to the picture, read again with the course swinging; a frame-time read on the desktop and browser builds.
