# Fast, but you can read it

Orb's stand-in, 14 December 2026, for the EP to route to Camera, VFX and Game Design. **A recommendation: my estimate of what Orb means, not Orb's word,** except where Orb is quoted. Made with AI assistance. Read, not run: Orb's playtest words of tonight (`docs/ep/reviews/orb-playtest-2026-12-14.md`), `docs/ep/vision.md`, `docs/design/pile-on-tuning.md`, and the Pile-On, camera and speed-line data on main. I have not opened a build, and nothing here has been measured.

## What Orb said

Tonight, of Pile-On alone: "I really stressed the 'high speed combat' early on in the game's development cycle but right now its cool but just way too fast and hard to tell what's going on." The game's own report, filed in the match, carries two tags together: **Confusing** and **Loved it**.

Orb has said the same thing before, each time about losing the thread and never about wanting less speed:

- 29 September (as recorded, not a quote): it's hard to follow when a fighter picks up a lot of speed; use simple motion trails, sparingly, to ground the viewer.
- 1 October (as recorded): the camera follows the launched fighter, so after knocking the opponent away Orb can't tell what their own character is doing. Zoom out when fast, but never below a minimum fighter size. Shake and slow motion: 2 of 10.
- In Orb's words, on blows: "instant-looking blows with an after-image", "so they look fast and leave a fluid afterimage blur".
- For the biggest impacts Orb picked speed lines and panel cut-ins. Slow motion and impact frames were offered and not picked.

So the fix is not a slower game and not slow motion.

## The rule

**Speed belongs to the travel. The meeting holds still.**

Getting somewhere can be as fast as we like: an enemy arriving, your lunge, a body you sent flying, the ground going by. The moment two bodies meet is where the player reads the fight, so that moment has to stay on screen long enough to see, with the picture still.

A second rule follows from it: **near your fighter, anything that moves is doing something to you.** Movement with no meaning is what turns fast into confusing.

## What must always be readable

| # | The player can always tell | That means |
| ---: | :--- | :--- |
| 1 | **Who I hit,** and whether it went down | The body you struck is seen taking the blow before anything else pulls the eye. A felled enemy is seen leaving |
| 2 | **Who is about to hit me** | Every wind-up aimed at you starts inside the picture, on a body that has been in the picture long enough to notice. The tell is on the body itself, never a marker drawn over it |
| 3 | **Where my target is** | One enemy is yours and stays in the picture. When it changes, you see and hear the change. The next one is seen arriving |
| 4 | **Where my own fighter is** | Never smaller than the minimum size, never off the picture, and the picture doesn't leave you to follow somebody else |
| 5 | **Where I am on the planet** | The small globe, and ground you could recognise the second you stop |

## What may stay a blur

- An enemy's arrival, until its last half-second.
- A felled enemy's flight, after the first third of a second.
- Your own lunge: it should look instant, with an after-image.
- Enemies who aren't your target and aren't winding up at you.
- The ground and the town while you travel.
- Rubble, sparks, trails.

## Small changes Orb could feel tomorrow

Not a retune: one or two steps each. In the order I'd make them.

**Game Design (numbers in `data/fight/horde.json`):**

1. **A breath after a fell, and an arrival you can see.** Today a felled enemy's place refills 2 ticks later, and the new body streaks in from 40 body heights in 16 ticks, about a quarter of a second. So every knock-down is answered at once by something crossing the screen faster than the eye. First values: refill after about half a second (`respawn.ticks` 2 to about 30), and the entrance over about half a second with its last stretch eased (`respawn.speedMul` 3.2 to about 2). Three are still in the fight nearly all the time. My rough sum: a run grows by under a minute, inside its 6 to 9. QA should read it.
2. **If one more:** the struck body's hold on a heavy, 7 ticks to about 10. Only that body holds; nothing else pauses. It is the moment Orb loves, held a hair longer.

**Camera:**

1. **The high-up picture first.** Orb: "when i fly high up there seems to be some distortions in the speed lines and how the camera handles movement". Rendering's record of 13 December found the planet's curve missing from the camera's sum, on main, worst high up. Before tuning anything, check whether Orb saw that fault. If so it is a fix, and it is already being proved.
2. **A top speed for the picture while a fight is on.** The calm picture already holds still while you and your target stay near the middle. When it does move, give it a ceiling in Pile-On, one step under today's, eased. Travel between fights may still go fast.
3. **The lunge.** The gentler lunge camera on Orb's "Pick" page is this same idea, and Orb hasn't answered it. See "Give Orb the dials".

**VFX:**

1. **A speed line always runs the way its body is moving in the picture.** If that fails at height, it is a fault to fix, not a look to tune. Same clip as Camera's first item.
2. **Let the trail carry the speed.** With the arrival slowed, a short streak behind an arriving enemy and an after-image on the player's lunge keep it looking fast. This is Orb's own ask of 29 September: trails, used sparingly, to ground the viewer. Nothing drawn over a fighter.

**Give Orb the dials.** Orb tunes by hand and likes it: on 31 October they "played with many tunings of the camera swing speed, the swing size, the zoom". Tomorrow's copy already has the extra keys for trying things. Put three steps on them: how fast enemies arrive, the picture's top speed, and the lunge camera old or new. Five minutes of Orb's thumbs will find the numbers faster than a week of ours. The game's report should print where the dials ended up.

Every change here takes the look gate and the usual readings before it goes anywhere but Orb's copy.

## Measure first, on Orb's own match (seed 11762653)

Four numbers, before and after, so "better" isn't a feeling:

1. How long an arriving enemy is on screen before its first wind-up.
2. How fast the picture moves, in screen widths a second, and for what share of the run.
3. How long after a fell before something else demands the eye.
4. The fighter's size on screen at the highest Orb flew, against the minimum.

One more, cheap: a flat-out lap of Planet 7 in seconds. Orb's own number of 29 September is 10 to 20 seconds, "anime-fast". If a lap is shorter than that on this planet size, the travel itself is over Orb's line.

## What I'm not proposing

- A slower fight, slow motion, or a pause of the whole fight on a hit.
- Markers, rings or arrows over fighters.
- Fewer enemies. Orb had "a big grin" beating down the hordes.

## The small globe's path (asked beside this)

Orb: "i couldn't seem to get the trajectory to change, I just followed the exact great circle track around the planet several times before I gave up." On 31 October the same globe pleased Orb because flying "some circles around the planet for fun" drew "an irregular orbital pattern". I think Orb expected that again: fly, fight, and the red line wanders, and bends toward where you chose to go. Today only a target more than 15° off the ring turns it, and the pack stays within a few body heights of you, so in practice nothing the player does turns it.

**What the player's own control should be:** not a steering stick. The stick keeps meaning left and right along the picture, as Orb asked on 31 October (a held direction should always feel like where the fighter is going). The ring turns with the player's own choices, in small eased steps. **Whom you go after:** flick to an enemy on the near or far side of you and strike it, and the ring leans a few degrees that way. **Where you send them:** a heavy that launches an enemy leans the ring a little toward the side it flew, and more when it was sent at a roof, which is the slight zigzag recorded on 1 October (launches vary their angle a little, and more when a building is the target). **Where you fly:** hold the dash flat out for a second and the gentle pull toward the nearest town applies in Pile-On too, though enemies are always near. Towns are where the roof smashes are, so the globe becomes a reason to travel. Never a turn with no press behind it, and no lap that retraces the last.
