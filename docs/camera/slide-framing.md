# Framing the slide (Camera, 2026-12-22, second version)

For the EP, for the throw milestone. **A proposal: nothing is built or run.** Every number is a sum (`runs/slide-framing/slide_sums.py`): Combat's slide arithmetic, thrown at 25 degrees to level ground at full power, through a camera that keeps to our movement limits. It's planned for the lengths World's parked fixes give (`docs/world/pending/stay-down`). 1 bh is a body height, a tick is a sixtieth of a second, and pixels are on a 720p screen.

## The answer

**The new lengths don't break the plan, because the extra ground all goes by in the fast part.** The camera can only come in once the body has slowed, and from there the slide is the same at every tier: the last 0.8 to 1.2 seconds, over the last 9 to 13 bh.

**So the last second of every long throw is the same shot.** The body grows from 72 pixels tall to 122, today's asked-for size in close brawls. Nothing cuts, blurs or slows down.

**Two things changed from the first version:**

1. **Tiers 1 and 2 don't need it, and can't have it.** Those slides are too short to split the screen.
2. **The try that works plays smaller than I said:** 77 pixels, not 96. The ground really passes 1.34 times as fast as I'd assumed.

## By tier

With Reduce flashing on, which is the default. The first number is on soil, the second on rock.

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| Length planned for, bh | 12 to 14 | 20 to 22 | 30 to 35 | 48 to 58, up to 64 downhill |
| The slide lasts, ticks | 56, 76 | 67, 88 | 79, 101 | 92, 116 |
| The screen splits at, bh apart | 26 | 24 | 22 | 21 |
| **Does it split?** | **No** | **No, but close** | **Yes** | **Yes** |
| Size at the stop, pixels | 67 | 45 | **122** | **122** |
| The camera starts to come in, tick | - | - | 29, 32 | 42, 46 |
| It's fully in, tick | - | - | 58, 61 | 71, 75 |
| Fully in before the stop, seconds | - | - | 0.35, 0.67 | 0.35, 0.68 |

- **Tier 1** is fine as it is: both fighters and the whole trench in one picture.
- **Tier 2 is the weak one.** It's also one picture, with the whole trench, but the bodies are only 45 pixels tall. I'd leave it for now, because the milestone shows tier 3.
- **Downhill:** a slope of 8 degrees starts the camera one tick later and leaves it 0.05 s longer. Tier 4's 64 bh throw hasn't been worked out on its own ground.

## What you see at tier 3

| The body's speed | Animation's beat (proud) | Pixels, Reduce flashing on | Off |
| ---: | :--- | ---: | ---: |
| 3,900 | first touch | 72 | 72 |
| 2,300 | the first try fails | 72 | 75 |
| 1,400 | **the try that works** | **77** | **97** |
| 600 | starts to get up | 107 | 122 |
| 0 | stopped | 122 | 122 |

**So with Reduce flashing on, the close picture is of the getting up, not of the try.** Two ways to change that:

- **Animation plays the working try later,** at about 900 units a second instead of 1,400. Then it would be seen at about 90 pixels. That's the cheaper one, and I'd ask for it.
- **The body is let run ahead in the picture** while the camera slows down first. That's already in these sums, using a fifth of the screen's width. More would push the body toward the split line.

## Where everything sits

| | The thrown body's side | The thrower's side |
| :--- | :--- | :--- |
| Share of the screen | 70% | 30% |
| Width shown, once close | 7.3 bh | 5.3 bh, at today's size |
| What's in it | 4.4 bh of trench behind the body, 2.9 bh of ground ahead | the thrower, whole |

- **The feet sit about 60% of the way down,** so the trench floor and the cut face show below them.
- **The whole trench doesn't show at tiers 3 and 4.** It's 4 to 9 times as wide as the close picture. When the fighters come back together the picture widens as it does today, but the trench may be off its edge.
- **The split can open while the camera is starting to come in.** The two reach the distance at about tick 25 to 34 at tier 3, though our look-ahead may open it sooner. The line should already be at 70/30 when it opens, so only one thing moves at a time.

## When it lets go

It eases back when the thrown fighter has control again, or as soon as the thrower comes close or attacks. If they dig in with LT, it lets go at the stop, because they're up at once.

**Not in a Pile-On:** the pack can hit you at any moment, so your picture stays as it is.

## Who sees what

| Match | What happens |
| :--- | :--- |
| **You're thrown by the computer** | Your side already has the 70% |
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
