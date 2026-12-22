# Framing the slide (Camera, 2026-12-22)

For the EP, for the throw milestone. **A proposal: nothing is built or run.** The times are sums on Animation's reference slide (tier 3 on rock, 3,000 units a second at first touch, stopped after 104 ticks; 60 ticks a second). 1 bh is a body height. Pixels are on a 720p screen.

## The answer

**As the slide slows, the picture comes in on the body, from 72 pixels tall to 122.** That's 1.7 times today's size, and the size Orb already asked for in close brawls (`closeBrawl`, 0.17 of the height). The split we already have keeps the thrower in view. Nothing cuts, blurs or slows down.

**The one rule: the slower the slide, the closer the picture.** While the body is fast, coming in would make the ground rush past quicker than our limit allows with Reduce flashing on, which is the default. So the camera comes in only as the speed allows.

| Tick | The slide (proud) | Speed | Body, pixels |
| ---: | :--- | ---: | ---: |
| 0 to 27 | touch, first try fails | 3,000 to 2,400 | 72, as today |
| 46 | the try that works | 1,500 | 96 |
| 64 | starts to get up | 600 | 122 |
| 104 | stopped | 0 | 122 |
| 125 | free to move | | 122, starts to ease back |
| about 165 | | | 72 |

**What it doesn't give:** the failed try still plays at today's size. With Reduce flashing off the body is at 122 pixels by about tick 50. On the shorter slides Combat measured (40 to 70 ticks), the picture has less time to come in.

## Where everything sits

| | The thrown body's side | The thrower's side |
| :--- | :--- | :--- |
| Share of the screen | 70% | 30% |
| Width shown, once close | 7.3 bh | 5.3 bh, at today's size |
| What's in it | 4.4 bh of trench behind the body, 2.9 bh of ground ahead | the thrower, whole |

- **The body drifts forward across its side,** from a third of the way over to just past the middle, as the trench grows behind it. That also lets the picture come in a little sooner.
- **The feet sit about 60% of the way down,** so the trench floor and the cut face show below them.
- **The split should open by itself early in the slide,** as the two pass about 20 bh apart. By the sums that's near tick 10 to 25, about when the first try fails. It opens already at 70/30, so the line doesn't move again until the slide is over.
- **The whole trench won't show.** At tier 3 it's 25 to 40 bh long. Art's whole-trench picture has the body at 4% of the height, and our split line keeps fighters above 5.5%. In Art's close picture the body is 7%, so this is closer than either.

## When it lets go

It eases back when the thrown fighter has control again, or as soon as the thrower comes close or attacks. If they dig in with LT, it lets go at the stop, because they're up at once.

**Not in a Pile-On:** the pack can hit you at any moment, so your picture stays as it is.

## Who sees what

| Match | What happens |
| :--- | :--- |
| **You're thrown by the computer** | Your side already has the 70% |
| **You throw the computer** | The large side goes to them until the slide ends, then eases back to you over 0.6 s. **This needs Orb's yes:** today your own side is always the large one |
| **Two people, one screen** | The split stays even, so nobody gets less. The body reaches 101 pixels, with 6.3 bh of width |
| **Over a network** | The thrown player gets the full screen of it. The thrower's picture stays on the thrower, so they see little of the slide until "pull out" is decided (`far-send-view.md`) |

**The question for Orb:** when you throw someone along the ground, may their side of the split be the large one until they stop? If not, it's an even split at 101 pixels, as with two people.

## What I need to check before building

1. **Read a real slide first:** when the split opens, how big the body is on each tick, and what the picture does today. My tick 10 to 25 is a sum.
2. **Slabs near the camera.** At this size a 1 bh slab in front of the line hides the body. The rule in `broken-ground.md` has to hold: nothing standing in front.
3. **The bigger split pane costs drawing time** beside a fresh trench. That's a reading for Performance.

**The work, if it's a yes:** one off switch in Camera's files, a check (size, speed of the ground, body and trench in view, no jolt), then a side-by-side in both flash modes at both screen sizes.
