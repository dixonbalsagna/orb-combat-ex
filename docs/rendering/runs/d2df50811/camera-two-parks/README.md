# Look gate: Camera's windup-nod and focus-ease together (Rendering, 2026-12-12)

**Verdict: pass. Land both.** The picture no longer drops when an enemy winds up, and that is easy to see. The focus fix is right but hard to see: I could see it once, when a new target was taken while the player hovered, and never during a lunge. The flash readings are the same with and without the patches, in both modes and at both sizes.

| | |
| :--- | :--- |
| Left | main at `d2df50811` |
| Right | main plus `windup-nod` (`9a599ffe`), then `focus-ease` (`03fa58f4`) |
| Match | one player, Orb's full state, the calm camera, planet 7's start town, seed 6, 1,800 ticks (30 s). The lunge in row 6 is seed 8 |
| Same match? | Yes: the same fight, tick for tick. The two cameras are more than 1% apart only in the moments below (197 of 1,800 ticks). In one more lunge, ticks 1363 to 1388, they are up to 0.8% apart, which I can't see |

## The moments

How far the picture moves in one tick, as a share of its height, at the start of each:

| | Moment | Tick | Main | Patched | Can I see it? |
| :--- | :--- | ---: | ---: | ---: | :--- |
| 1 | **Wind-up, player still** | 400 | 3.7% | 0.0% | **Yes, plainly.** Main slides a fifth of its height (19.5%) in 12 ticks with nothing to explain it. Patched holds still |
| 4 | **Wind-up during a lunge** | 1389 | 3.3% | 0.3% | **Yes.** Main drops 18% |
| 5 | **New target, player hovering** | 1726 | 3.2% | 0.5% | **Yes, in slow motion.** Main starts at full speed; patched builds up to it. At most 8% of the height apart, and together again in 0.4 s |
| 2 | New target in a lunge | 476 | 3.4% | 3.0% | No. The lunge moves the picture by itself |
| 6 | The strongest one in a lunge, of 36 matches | 1062, seed 8 | - | - | No. The cameras are 1 to 2% apart |
| 3 | Roof look | 813 | same | same | No difference, as intended |

**Where the focus fix acts.** In 36 matches of 50 s (30 minutes), 42 target changes started harder than the camera's limit on main and not on the patched side. The player was in a lunge on only 5 of those ticks, so most are like row 5: a soft start instead of a hard one, just before the lunge.

**Nothing looks worse.** At tick 400 the enemy that wound up is cut by the bottom edge for a few ticks on the patched side, then flies into the picture before its blow, as Camera's park says.

**How I judged smoothness:** from stills and the camera's position at every tick. I haven't felt it with a pad in my hands.

## The zoom coming in: it never happened, so I can't show it

In eight matches of 250 s (33 minutes) the picture never came back in by more than 5%, on main or patched. The numbers say why, at the first power tier: the calm camera sits at 0.864 with no enemy near and 0.72 in a fight, 18% apart, and `POC_Z_BAND_IN` only lets it come in when it wants to by more than 25%. So the first fight widens the picture and it stays wide.

That is main's rule, not these patches'. **For Camera:** is it meant? `pile-on-camera.md` line 39 still says it comes in after 1.5 s past a dead band of 15%; the code has 5 s and 25%.

The jolt focus-ease fixes there is covered only by Camera's own held-still check.

## Flash

| Size | Mode | Main (full size, half size) | Patched |
| :--- | :--- | :--- | :--- |
| 960 by 540 | Reduce flashing on | 2.5, 2: pass | the same |
| 960 by 540 | off | 2, 2: pass | the same |
| 1024 by 768 | on | 2, **3: over our gate** | the same |
| 1024 by 768 | off | **3**, 2: **over our gate** | the same |

**The reading of 3 is main's own**, at ticks 588 to 626 on both sides, where the two cameras are in the same place. It is over our gate of 2.5 but not over the standard's limit of 3. It is **one player** in the pale town, so the calm camera doesn't always keep that town under the gate. I haven't looked for the cause.

## Pictures

Not in the repo, because they show fighters: `docs/rendering/img/camera-two-parks/` on this PC. Each moment has stills and a loop at about real speed, numbered as in the table.
