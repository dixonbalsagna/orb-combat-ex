# The Pile-On camera: a plan (Camera, 2026-12-10)

Orb, after single-player Pile-On on build fdc0ed4d: the camera "is rapidly trying to change tracking priority across all the fighters on screen", the screen shifts "in erratic patterns", and it could cause motion sickness. Orb asks for "serious overhauls made to the camera system to accommodate multi-fighting".

This plan answers that. Its basis is the stand-in's feel page (`docs/ep/proposals/pile-on-feel.md`, sections 1 and 2: Orb's voice as best guessed, not Orb's word). Its diagnosis is in `docs/camera/runs/4d67dcd6/pile-on-diagnosis/`.

## What is wrong (the diagnosis in short)

The one view frames every pack body in the fight within 8 body heights. The pack churns every few tenths of a second: a body rushes in, its weight ramps in over 10 ticks, it is beaten, and its weight drops to 0 in one tick. Each join and drop moves the set's edges, so the zoom and the centre pull follow. Who is framed changes about 260 times a minute. The drift reverses about 4 times a second and the zoom 2 to 3 times a second. Your fighter stays still on the screen while the world swings round them. A smaller second cause: the view follows your own fighter tightly, so every dash and turn moves the world too.

## The rule

The stand-in's rule, taken whole: **the picture belongs to the player.** The one view holds two things:
- your fighter;
- the one enemy you are fighting (the focus).

Every other enemy is seen when they fit and never pulls the picture wider, moves its centre or is followed. (Until 2026-12-12 there was one exception: an enemy winding up at you from outside the picture moved it. It's gone: see "No move for a wind-up" below.)

## The fixes, in order

Each one sits behind its own switch in `data/camera/swing.json` pieces, off on main and on in a trial build for Orb. Each gets a look pair and the sweep numbers before and after.

### Fix 1: pile-on-calm (the first park)

All of it only in a horde match, and only in the one view (a split is fix 2).

1. **Who is framed.** Your fighter plus one focus enemy:
   - the focus is the kept target when that is on;
   - otherwise it is the nearest pack body in the fight that is fighting you.
   - The focus changes only when another enemy has been nearer by 2 body heights for half a second, or when the focus goes down or away. Then the picture holds the focus's last place for half a second, so the knock-out is seen, and eases to the next.
   - Other pack bodies have no weight for the size or the centre.
   - (A body winding up at you outside the picture joined too, until 2026-12-12: see "No move for a wind-up" below.)
2. **A still zone.** The aim doesn't move while your fighter's chest stays inside a box in the middle of the picture (first values: 0.38 to 0.62 of the width, 0.55 to 0.80 of the height) and the focus stays inside the keep box (0.10 to 0.90). When one of them leaves their box, the aim moves only far enough to bring them back to its edge, not to the centre. Small moves in a brawl cost no camera motion.
3. **One eased move.** The aim goes through a critically damped follower before the one view's ease:
   - it settles in about 0.6 s;
   - its acceleration is capped at about 0.8 of the width a second squared;
   - the ease doesn't lead into the follower's changes;
   - a give rule (as the reduced pan cap has) lets it move faster only when someone it keeps would otherwise leave the picture.
4. **The zoom is earned.** It goes out, eased by the follower, when your fighter and the focus need it. It comes in only after they have had room for 5 s, past a dead band of 25%. In practice it stays at the width of a fight once the first one has begun: that width and the width with no enemy near are 18% apart, under the band. That is kept on purpose (2026-12-12): coming in at each rest between waves and out again for the next would be two more moves a wave that nobody asked for.

**Targets for fix 1, on the probe's six runs:**

| | Today | Target |
| :--- | :--- | :--- |
| Who is framed (line 1) | 260 a min | 6 a min at most, never two in 2 s |
| Drift reversals (line 5, turns included) | up to 6.8 in any 10 s, plus about 68 a min after turns | at most 4 in any 10 s, turns included |
| Zoom reversals (line 6) | 13.6 per 10 s | at most 2 in 10 s |
| Zoom change in a second (line 6) | up to 42% | at most 20% |
| Moving faster than 0.25 w/s | 58% of the time | under 10% |
| Lines 3, 4, 9, 10 | pass | still pass |

These come from `pile_probe.gd`, which turns into `render/camera/tests/pile_calm_check.gd` with the park, plus horde_view_read's rows (no pack body in reach out of every picture more than 15 ticks, no pop).

**Cost:** about one long Camera session for the code and the check, then the look pair (the web pair builds, both flash modes). Render only, so the golden can't move.

### Fix 2: two players and the split

The pair rules stay as they are. The pack never opens, closes or moves the split: the split decision reads the seats only. Each pane takes fix 1 for its own player and focus. Measured with the probe's two-seat and join runs before and after.

### Fix 3: look where you fly, and the Camera motion setting

- **Look where you fly.** In a sustained fast flight (over a speed for 0.3 s), the still zone's box slides a little toward where you are flying (up to 0.08 of the width), eased, so the enemy you are flying at comes into view first. It moves the box, not the camera, so it doesn't fight the still zone.
- **Camera motion: Steady, Standard, Lively.** One setting that scales three things at once: the still zone, the follower's settle time and the acceleration cap. Steady is the tightest, and Reduce motion picks it. It needs a Settings row (UI) and its words (Legal).

### Fix 4: launch shots in a pile

The launch shots stay for you being launched and for your full heavy launching your focus. No shot chases another pack body sent flying: that is the strip's job (fix 5). In single player today no shot starts in a pile (measured: 0 a minute), so this is a guard for two players and for later fighters.

### Fix 5: the knockback strip (Orb's picture-in-picture; plan only, low priority)

Orb: "a thin, wide strip-shaped cut-in PiP at the edge of the screen when a knockback happens, or a voice line occurs". The stand-in's section 2 is the spec: what opens it, the size (about 45% by 12% along an edge), a slide in and out in 0.1 s, one at a time, no sooner than 6 s after the last.

It is built from two pieces:
- the cut-in strip that already exists (a second live view, its slide and its placement under the plates);
- the parked damage inset (`docs/camera/pending/damage-inset`), which points that view at a place, a building or a crater.

What is new: the thin straight shape, the knockback and voice-line triggers, the ration, and "on the side the enemy flew".

- **Cost:** about two Camera sessions plus VFX's and UI's checks.
- **Frame rate:** it costs a second drawing of the world (about 0.45 ms on desktop and 3 ms on the web at a 4x slowdown, as measured for today's strip), so it is off wherever the frame rate is short.
- **When:** after fix 1 passes and Orb has played it, in the alpha's second half: the strip only earns its place once the main picture is calm.

### Strips under Reduce flashing (a proposal for VFX and Legal)

Today every cut-in strip is a still picture under Reduce flashing, the default. A calm live version could be:
- the strip's own camera held level, with no shake, no push and no zoom punch;
- its pan capped at the reduced pan cap's pace;
- a 0.1 s slide in and out with no flash and no white frame;
- no speed lines or impact frames inside it;
- the still picture kept as the fallback, chosen by a setting or when a clip fails the flash check.

VFX says what in the strip could flash. Legal says whether a live picture under Reduce flashing is within the register. Orb's taste applies. Nothing is built until both agree.

## The stand-in's extras

- **The still zone** is the heart of fix 1.
- **Look where you fly** fits once it moves the box rather than the camera; as a camera lead it would fight the still zone.
- **The setting** fits.
- **No arrows over anyone:** agreed. Nothing in this plan draws one.

None of the three extras fights the rest as planned.

## The stand-in's pass lines

| Can be read today | Needs more |
| :--- | :--- |
| 1, 3, 4, 5, 6, 9, 10 (`pile_probe.gd`; 3 and 5 are new readings) | 2 and 7 need the kept target on; 8 needs the swing measured with a target; 11 passes by construction (the rig never rolls) |

I take the eleven as first values. Line 5 should count reversals after a turn too, above a speed: a turn shouldn't swing the world either.

## Status, 2026-12-11

- **Fix 1 is parked** in `docs/camera/pending/pile-on-calm/`, with the stand-in's six changes (`docs/ep/reviews/pile-on-camera-plan-review.md`):
  - the focus is the body your blows go to;
  - focus changes are counted only when they move the picture;
  - a readable size floor;
  - the wind-up exception counted;
  - a comfort reading, a 5-second still row and a stand-and-fight player.
- **It acted only in a Pile-On with one player in it,** until calm-two (2026-12-12, below). A first try at two players (each pane framing its own focus, the one view keeping two seats in their keep boxes) made two-player Pile-On worse: jerk five times higher, the player off the picture for about 10 ticks a run, and splits flipping 9 times a minute against 2. So fix 2 stays its own window, and the switch leaves two players exactly as main.
- **The blow push is rationed** under the switch (your own big blows, at most one every 10 s). This wasn't in the plan: each push is a zoom in and out, and with the pushes on, line 6 failed.
- **Two lines the camera can't meet alone:**
  - A wind-up at you that begins outside the picture happens 0 to 3 times a minute, because the picture no longer holds every enemy in reach. The stand-in's "enemies only wind up where you can see them" is the sim-side answer.
  - Line 3 (your fighter moving a quarter of the width in a second) reads worse with a still zone by design: your fighter moves inside the box instead of the world moving round them.

## Carry-frame, 2026-12-11

Simulation's flight slots (`docs/sim/fall-flight-api.md`, behind `data/fight/horde.json` `flight.enabled`, off): a felled body flies on in slot 5 to 8 while its place refills. The camera reads cue `horde_carry` and swaps its own state for the two slots the way the sim swaps them, first thing in its tick: each body's framing weights and wind-up flag, and every slot number it holds (a focus, a partner, a held target, a shot's body). The flier is then framed as a launched pack body in its place is, and a carried focus is let go as a knock-out is (a body in flight is not in the fight), with the still half second. The rig's per-slot state grows to the match's nine slots. Its framing loops walk every body, flight slots too: they frame bodies, not places, and a flier left out would drop from the picture. The test pads' place loops stop at `SimHorde.placeEnd()`. `pile_calm_check`'s carry rows compare a carried flight with the same flight in place, picture for picture.

## Roof look, 2026-12-11 (parked: docs/camera/pending/roof-look)

Game Design's row asks for roof hits inside the picture at least 90%. `pile_calm_check --roof` reads it with World's roof send and pack landing on.
- **On main's calm camera:** 4% (1 of 28 contacts over 22 one-player runs).
- **Why:** a roof send lands 1 to 23 body heights below the player (median 10.8), and the calm picture shows about 3 below the player's chest.
- **The roof look:** from a seat's roof send until half a second after its contact, the planned contact (World's `launch_depth`) is kept in the keep box as a focus is. The player's still box opens up and down, and the goal's pace term is held, so the follower eases down to the roof and back.
- **What it reaches:** 32% overall, and 9 of 10 of the contacts at most 10 bh below and 10 aside. The deeper ones would need a fast pan or a large zoom, which the calm camera doesn't make.
- **The rest:** a sim-side lever (a maximum drop for a roof, or a lower fight over the town) or a re-judged row, routed through the EP.

## Roof joint read, 2026-12-11 (main e9152be4e: World's cap, Encounter's lean, the roof look)

`pile_calm_check --roof --roof-wide`, with the roof, pack landing and the row allowance on, one player, 22 runs:
- **25 of 26 roof contacts seen (96%; GD's line 90%), all on the contact tick.** Without the roof look, 4 of 26 (15%).
- **Contact depth:** median 5.4 bh below the player (1.1 to 12.0), 5.2 aside. 22 of 26 are inside 10 bh of the player at the contact; the cap is judged from the sender when the send is planned.
- **The camera doesn't react to a roof contact.** The contact makes no shake (a house is under the 200-unit collapse-shake height), and there is no pan or zoom step.
  - 3 of 26 contacts had the shake rise on or after the tick. Each was a blow's hit shake (k 6) at the player, 0.8 to 1.0 bh from them. The shake rises on about 6% of all ticks in a Pile-On brawl, which predicts about 3.
  - So the frame shifts on the tick after a contact are the brawl's blow shakes. No hold-still was needed.

## No move for a wind-up, 2026-12-12

The calm picture had one exception: it moved for an enemy that began winding up at the player from outside it. In Orb's build (50c46fcd, every trial switch on, one player) that was read on 36 runs of 60 s, against a second camera on the same matches that never made the move:
- It fired 1.4 times a minute (52 in 36 minutes), and 2.0 a minute in waves 5 to 8.
- It wasn't a gentle widening. The picture dropped by about a sixth of its height (median 18%), most of it in 0.13 s, and mostly stayed there. The goal's step rode the follower's pace term, which has no cap (the fault the roof look also met).
- 50 of 52 were for an enemy at the bottom edge, about 2 body heights below the player, where the pack circles. 38 of 52 were already back inside on the first tick.
- **It showed the player nothing the picture didn't already show.** A pack blow needs its enemy within 1.5 body heights of the player (4 for a speedster), so the enemy flies into the picture by itself before it strikes. Over 48 minutes and 2,462 enemy blows, none came from an enemy that had never been in the picture, with the move or without it.

So the picture no longer moves for a wind-up (`CamParams.POC_WIND_MOVE` false). What it costs: in waves 5 to 8, 2 of 1,378 blows (both a speedster's) came after the enemy had been in the picture for only 2 and 3 ticks, where the old move gave at least 6.

`pile_calm_check` holds both: the picture never moves for a wind-up, and no enemy blow comes from an enemy that was never in the picture. `--wind-move` puts the old move back, and the first row fails.

## A jump of the aim is eased, 2026-12-12

The follower does two things: it eases toward where the picture should be (its *approach*, with a limit on how fast it may speed up or slow down), and it keeps pace with the bodies it follows, so a flying player isn't left behind. The pace had no limit, and it was read from how far the aim moved, whatever moved it. So whenever the aim **jumped**, the jump was taken as pace and the picture jolted after it. Three things make it jump: a new focus enemy, the zoom coming in (the player's box shrinks with it), and, until it went, the move for a wind-up.

- **The rule now:** the pace is only ever what the kept bodies moved themselves that tick. Any jump is the approach's, eased (`CamParams.POC_FOCUS_EASE`).
- **Proof with nothing else moving** (`pile_calm_check`'s refocus row: the sim held, the player's target switched): 0 of 26 switches pass the limit, over main's data and Orb's build state. The old way, 23 of 26 did, by up to 18 times the limit.
- **In play** (Orb's state, 12 runs of 60 s): hard starts from a focus change, 1.75 a minute before and 0.17 after. A new focus that was out of the picture comes in a tick later (3 ticks against 2).
- **What it doesn't touch:** the picture still starts abruptly after the player's own lunge, about 37 times a minute. That is the pace doing its job with no limit on its start, and it's being measured separately.

## Hard starts are counted, 2026-12-12

`pile_calm_check` now counts how the calm picture starts and stops, split by who caused it: the player (a lunge, a blow or a flight in the last quarter second) or not. A hard start is a change of the picture's speed, in one tick, past the camera's own top limit (POC_ACC x POC_GIVE).

| A minute, four runs | Main's data | Orb's build state |
| :--- | ---: | ---: |
| The player caused it: hard starts / violent ones / snaps at the edge | 57.0 / 19.9 / 0.4 | 57.4 / 23.3 / 2.3 |
| The player did nothing: hard starts / turns of the drift | 2.6 / 0 | 1.1 / 0 |

**It is a ratchet** (`HARD_MAX`): these numbers with a little to spare, as a change to the fight reshuffles the matches. Lower it when the camera gets better; never raise it to pass.

## Two players, 2026-12-12 (calm-two: step 1 of `pile-on-two-players-plan.md`)

While both players are in one view, the calm follower holds the two of them in a shared middle box (0.35 to 0.67 across, 0.34 to 0.76 down), and nothing else moves it: no enemy, not even the one either is fighting. The split is still today's, decided by how far apart they are. Each half has its own calm follower (calm-panes, below).

- **It lands in the middle.** While both stay in the box the picture rests. Once one leaves it, the picture goes on until the pair is back in the middle, not just inside the box's edge. While neither has gone anywhere for 0.6 s it drifts to the middle, slowly. The first version stopped at the edge, so the fight sat in an outer third 40% of the time, with enemies under the planet map (Rendering, `docs/rendering/runs/fac7f3815/calm-two/`).
- **It comes in when they do.** They are drawn at one size, about 8.9% of the height, whoever is near. The picture pulls back as they part and comes in again, eased, as soon as they are together. The first version waited, as the one-player view does, and could stay too wide for 14 seconds.
- **It takes up a lunge gently:** a player's own pace is picked up at no more than 10 widths a second squared, and no more than 1 width a second of it. The edge still keeps him in.
- **The shared view stays the follower's while the split opens and closes,** so it never changes hands on screen. What the picture was off its aim as the follower takes over melts away, and never pushes a player past the edge.
- **The split may open at once** only when the two fill most of the view *and* are flying apart. Judged on distance alone, two players standing 18 body heights apart had the split open and shut every second and a half. While they fly apart, the zoom on the screen is what counts: it comes out no faster than the comfort limit, so it trails the view's own.
- **A half's own aim can step in one tick** as the split opens or closes. The momentum used to hide that; now the picture keeps the pace it had, and what it is off melts.
- **An angled shot's height** is eased to as it begins, not jumped to. The one-player view does the same since pitch-ease (2026-12-13); until then it took the jump as the player's own pace and went there in a few ticks. `CamParams.POC_PITCH_EASE` turns that off.
- `CamParams.POC_TWO` turns it off.

## Each half of the split, 2026-12-13 (calm-panes: step 4 of `pile-on-two-players-plan.md`)

While the split opens, is open and closes, each half follows its own player the way the one view follows the pair, and nothing else moves it: no enemy, no speed.

- **A box round his place in the half** (0.09 of the screen's width each way across the divider, 0.20 along it). While he stays in it the half rests. When he leaves it the half moves only as far as brings him back to its edge.
- **One size,** 7.8% of the height for a fighter at tier 1 near the ground, a little smaller high up. A lunge doesn't change it. **In a long fast flight the half pulls back,** until the scenery crosses it no faster than 1.1 widths a second or he is 4.8% of the height, and comes in again after. At one size the houses swept past faster than before (Rendering's clip of a parting).
- **He never leaves his half,** nor comes nearer the divider than 4% of the width. As the split opens that line comes in gradually, from wherever he stands: taken at once, it threw the picture across when he stood on its far side. As it closes the line lets go, since the two pictures become one.
- **He's placed where he is drawn,** on the planet's curve (`curve.md`), in the one view and in the halves. High up he is drawn further from the middle than a flat world would have him.
- **The sides follow the pair at once in the one view,** where nobody can see which half is whose. They used to wait a second, so two players who had just flown past each other were carried across the screen as the split opened.
- **The split opens through the low angle of a climb** when the one view can't hold the two. It used to wait for that shot to end.
- **The opening runs at one speed.** It used to start fast, for a player on his way out, and slow down halfway, and the picture jerked with it. Now it takes 0.28 s all the way for a player on his way out, and the ordinary 0.45 s otherwise.
- `CamParams.POC_PANES` turns it off.
