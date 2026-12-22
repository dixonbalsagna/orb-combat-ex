# Framing the slide (Camera, 2026-12-22, third version)

For the EP, for the throw milestone. **A proposal: nothing is built or run.** Every number is a sum (`runs/slide-framing/`): Combat's slide arithmetic, thrown at 25 degrees to level ground at full power, through a camera that keeps to our movement limits. It's checked at the lengths Combat measured on World's mended trench: 14, 24, 36 and 57 bh at tiers 1 to 4, and up to 26 and 40 at tiers 2 and 3. 1 bh is a body height, a tick is a sixtieth of a second, and pixels are on a 720p screen.

## The answer

**The new lengths don't break the plan, because the extra ground all goes by in the fast part.** The camera can only come in once the body has slowed, and from there the slide is the same at every tier: the last 0.8 to 1.2 seconds, over the last 9 to 13 bh.

**So the last second of every long throw is the same shot.** The body grows from 72 pixels tall to 122, today's asked-for size in close brawls. Nothing cuts, blurs or slows down.

**What the third version corrects:** the second said tier 2 stays in one picture. At the measured lengths it usually won't (see "When the screen splits").

## By tier

With Reduce flashing on, which is the default, for a computer you threw.

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| Measured length, and the longest, bh | 14 | 24, 26 | 36, 40 | 57 |
| The slide lasts, ticks | 61 | 80, 89 | 89, 104 | 108 |
| **Does the screen split?** | **No** | **Usually** | **Yes, at once** | **Yes, at once** |
| Size at the stop, pixels | 64 | 122 if it splits, about 40 if not | **122** | **122** |
| The camera starts to come in, tick | - | 18, 19 | 31, 33 | 45 |
| It's fully in, tick | - | 47, 48 | 60, 62 | 74 |
| Fully in before the stop, seconds | - | 0.55, 0.68 | 0.48, 0.70 | 0.57 |

- **26 and 40 bh fit.** A longer slide only gives the close picture more time.
- **Tier 1** is fine as it is: both fighters and the whole trench in one picture.
- **Downhill:** a slope of 8 degrees starts the camera one tick later and leaves it 0.05 s longer. Tier 4's 64 bh throw hasn't been worked out on its own ground.

## When the screen splits

From the code, for a computer you threw, or two people on one screen:

1. **At once, if the throw leaves at 4,000 units a second or more.** At full power that's every throw at tiers 3 and 4 (5,300 and up) and none at tier 1 (about 3,000). Tier 2 sits on the line: 4,208 thrown at 20 degrees, 4,075 at 25, 3,943 at 30.
2. **Otherwise by distance.** The camera looks 0.35 s ahead and waits 0.25 s. A tier 2 slide of 24 or 26 bh opens it at about tick 33. One of 20 or 22 bh never does.

**So the shot should go with the split, not with the tier.** If the screen is split during a slide, the thrown side comes in. If it isn't, it stays one picture. At tier 2 that means two throws that look alike can be shown two ways. If that looks wrong when I read real slides, the cure is a rule for throws alone, not a new number for every launch.

## What you see at tiers 3 and 4

Animation has moved the beats to these speeds, at every tier.

| The body's speed | Animation's beat (proud) | Pixels, Reduce flashing on | Off |
| ---: | :--- | ---: | ---: |
| 2,300 | the first try fails | 72 | 75 |
| 900 | **the try that works** | **93 to 103** | **117 to 123** |
| 400 | starts to get up | 121 to 123 | 122 |
| 0 | standing | 122 | 122 |

**So the working try is seen as the camera arrives, and the getting up at full size.** The body is also let run ahead in the picture by a fifth of the screen's width, so the camera can slow down before it does. More would push the body toward the split line.

## Where everything sits

| | The thrown body's side | The thrower's side |
| :--- | :--- | :--- |
| Share of the screen | 70% | 30% |
| Width shown, once close | 7.3 bh | 5.3 bh, at today's size |
| What's in it | 4.4 bh of trench behind the body, 2.9 bh of ground ahead | the thrower, whole |

- **The feet sit about 60% of the way down,** so the trench floor and the cut face show below them.
- **The whole trench doesn't show at tiers 3 and 4.** It's 5 to 8 times as wide as the close picture. When the fighters come back together the picture widens as it does today, but the trench may be off its edge.
- **The line should open at 70/30 already,** so only one thing moves at a time. At tiers 3 and 4 it opens well before the camera comes in. At tier 2, when it opens by distance, it opens while the camera is coming in. That's the awkward one.

## When it lets go

It eases back when the thrown fighter has control again, or as soon as the thrower comes close or attacks. If they dig in with LT, it lets go at the stop, because they're up at once.

**Not in a Pile-On:** the pack can hit you at any moment, so your picture stays as it is.

## Who sees what

| Match | What happens |
| :--- | :--- |
| **You're thrown by the computer** | A throw of 4,000 or more already gets today's follow shot: one picture on you, no split. The same close shot goes there, about 10.5 bh wide at the end. A slower throw goes by distance, and your side has the 70% |
| **You throw the computer** | The large side goes to them until the slide ends, then eases back to you over 0.6 s. **This needs Orb's yes:** today your own side is always the large one |
| **Two people, one screen** | The split stays even. The body reaches 101 pixels, with 6.3 bh of width, and gets there 10 ticks sooner |
| **Over a network** | The thrown player gets the full screen of it. The thrower's picture stays on the thrower, so they see little of the slide until "pull out" is decided (`far-send-view.md`) |

**Orb picks from two clips of the same throw:** the large side on the thrown fighter (70%, 122 pixels), or an even split (101 pixels). The share is one number, and the large side is its default.

## What I need to check before building

1. **Read a real slide first,** at tiers 2, 3 and 4 with World's fixes on: when the split opens, how big the body is on each tick, and what the picture does today. During the first half second the ground passes faster than our limit at any readable size, so I need to see how today's camera handles it. These sums leave that part alone.
2. **Slabs near the camera.** At this size a 1 bh slab in front of the line hides the body. The rule in `broken-ground.md` has to hold: nothing standing in front.
3. **The bigger split pane costs drawing time** beside a fresh trench. That's a reading for Performance.
4. **Crests and hops.** The sums assume the body never leaves the ground. One of World's 16 throws still did.

**The work, if it's a yes:** one off switch in Camera's files, a check (size, speed of the ground, body and trench in view, no jolt), then a side-by-side in both flash modes at both screen sizes, with the state printed that proves the new code ran.
