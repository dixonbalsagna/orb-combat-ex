# Seeing the ground from up high: the height tilt (Camera, 2026-12-15, paper)

Orb's playtest of 355e8646, item 6 (`docs/ep/reviews/orb-playtest-2026-12-15.md`): flying straight up, the ground leaves the picture too soon and there's no view from up high. The camera should adjust subtly to keep the ground in the shot. These are the camera's facts for the stand-in's spec. Nothing here is built. The arithmetic in section 2 was checked by a probe run the same evening (`docs/camera/runs/bc84fe09b/horizon/`): the ground lasts about twice as high as the first arithmetic said, so sections 2 and 4 now carry the measured numbers.

## 1. How the picture works today

- **The lens and the angle.** The lens is 30 degrees top to bottom (15 above and below the middle). The camera is level (pitch 0) unless a shot tilts it. `CameraRig.frame` raises the camera and tips it down for a positive pitch. A negative pitch is a low angle, looking up.
- **Where the fighter sits.** In the plain picture the fighter plane sits at 0.7 of the height. The eye is level with the middle of the screen. The one-player Pile-On keeps the player in a box from 0.55 to 0.82 of the height, drawn at 12% of the height whatever his altitude (the 14 December probe, `docs/camera/runs/f53caca62/high-flight/results.txt`). The duel's pane cameras zoom out with height instead (`ALT_START` 3 body heights, down to 0.69 of the size by about 21).
- **Shots that tilt today**, each eased in and out, a few seconds at most:
  - Low angles (looking up): the angle shot -7 over towns and mountains, the reveal -6, the swing -4 or -6, the scape -4, the ring's turn -6, the landing -6, the transformation -8.
  - The one high angle (looking down): the angle shot's +5.5 over ocean and forest, during an exchange. At the EP's look gate of 2026-10-22, 5.5 degrees kept about a third of the frame for the horizon and sky; 10 took all of it.
- **How tilts combine.** There is one pitch for the whole picture, shared by both halves of a split (`_pitch_now`). High angles add up; low angles take the lowest. A jump of more than 1 degree in a tick is a cut, so the tilts change by less than that.
- **Height and pitch together.** A pitch also moves the camera's height. With one player, pitch-ease (below) treats that height as the shot's own aim and not as the player moving. Several placement rules switch off while any pitch is on, because "the height is the shot's": the one view's up-down keep (`split_rig.gd` about line 3618), the one-player box's up-down placement (about 4228) and the flat placement sum (about 4773). That is fine for a two-second shot, but a tilt that stays on up high would switch them off too.

## 2. Why the ground goes so soon: the horizon dips

Rendering draws the ground on a true globe (`render/shaders/bend.gdshaderinc`, `globe_place`). From a height H over a planet of radius r, the horizon sits `acos(r / (r + H))` below level. The lower edge of a level picture is 15 degrees below level, so once the dip passes 15 degrees, no ground is left in the picture.

**Corrected by the probe.** The camera stands about 1,170 units in front of the fighter at fight size, and in front is round the planet too. So the camera sits on a slope of the globe that tips its level view up by that distance over the radius: 5 degrees on the small planet, 2.7 on the standard one. The first arithmetic missed this and gave 4.5 and 10 body heights. With the camera where it really stands, the sum matches the drawn horizon (to 0.001 of the height on the standard planet, within 0.015 on the small one from 4 body heights up).

| Planet | Horizon, standing | Ground leaves the picture at (measured) |
| :--- | ---: | ---: |
| Small (r 13,038) | 0.65 of the height | about 8.5 body heights (main's data), 10 (Orb's state) |
| Standard (r 24,446) | 0.65 of the height | about 14 (main's data), 15 (Orb's state) |

In Orb's state a climbing player is held at 0.55 of the height, not 0.70, so the eye is lower and the ground lasts a little longer.

**The horizon is an angle,** so zooming out or moving the fighter up the frame doesn't bring the ground back. Only two things do:
- a downward tilt (Camera's);
- a flatter drawn curve for the far land (Rendering's, with a trade-off: the ball look is a planet-scale cue).

Holding the horizon at 0.85 of the height all the way up is not subtle (measured, main's data):
- small planet: 12.7 degrees at 20 body heights, 25 at 50;
- standard planet: 7.5 degrees at 20, 17.5 at 50.

## 3. What pitch-ease and reveal-high already do (both landed today)

- **pitch-ease (882589c4c).** In a one-player Pile-On, when an angled shot begins, the picture eases to the shot's height over about half a second instead of jumping. The sharpest tick went from 1.34 to 0.04. Before, the follower took the camera's change of height as the player's own pace. This is the mechanism a height tilt needs too: the tilt moves the camera's height, and that must not read as the player moving.
- **reveal-high (e3e80b84d).** No fast-flight reveal starts above 20 body heights over the ground. The reveal opens the picture out and tilts it 6 degrees up toward the sky. Up there it only halved the player and swept the sky past: 23 to 36 violent starts a minute when climbing fast. A reveal already under way plays out. So above 20 body heights nothing tilts today, apart from the rare angle and swing shots.
- **What it means for this ask.** Neither keeps the ground in the picture. reveal-high removed a tilt the wrong way, toward the sky, so it clears room for a steady one the right way.

## 4. What I'd change: a height tilt

A slow downward tilt that grows with the framed player's height over the ground below him and holds the horizon at a set place in the frame, up to a cap. Past the cap the ground sinks out gradually instead of at once. First values, to be set from stills on Orb's pick:

- **The rule.** The tilt is just enough to hold the horizon at `HT_HORIZON` 0.85 of the height (the bottom 15% is ground), capped at `HT_CAP` 12 degrees. The tilt follows the drawn planet's radius, so it tilts sooner on a small planet. Near the ground the tilt is 0, so ground fights keep today's look unchanged.
- **What that gives** (the probe's exact sum, with the tilt's swing; Orb's state within a degree or two body heights):

| | Small planet | Standard planet |
| :--- | :--- | :--- |
| Tilt starts at | about 4 to 6 body heights | about 8 |
| At 10 body heights | about 7.5 degrees | about 3 degrees |
| At 20 body heights | 12 degrees (the cap) | about 8.5 degrees |
| Ground leaves the picture at | about 24 body heights (today 8.5 to 10) | about 42 (today 14 to 15) |
| With a 15-degree cap, ground leaves at | about 29 | about 53 |

  (The camera swings round the fighter as it tilts, so it rises a little and needs slightly more tilt than a level reading says; these figures include that.)

  A higher horizon (0.80) shows more ground and tilts more; 0.90 shows a thin band and tilts later. That and the cap are the two dials for the stand-in and Orb.
- **The ease** (Orb's rule: camera moves always ease):
  - The height it follows is smoothed over about 0.8 s, with a dead band of about 2 body heights so bobbing doesn't nod the picture.
  - The tilt turns at most about 4 degrees a second (0.13 of the height a second), with a capped acceleration, so it never starts with a jolt. That is far under the 1 degree a tick that counts as a cut.
  - On a fast climb the tilt lags: the ground drops briefly and comes back as the climb slows. On the small planet the tilt needs about 0.7 degrees per body height from 10 to 20, so a cruising climb (20 body heights a second) would need 14 degrees a second; 4 is the trade between the ease and the ground. On the way down it eases back to 0 before he lands.
- **With the shots:**
  - The tilt is the base the shots ride on. A low-angle shot lowers it by its own degrees.
  - A high-angle shot takes the larger of the two, so the angle shot's +5.5 doesn't stack to 17.
  - The low-angle limit that keeps the camera above the ground is untouched, because near the ground the tilt is 0.
- **The rules that switch off under a pitch** (section 1) must test the shot's pitch only, and place the player through the pitched projection, which already exists (`_refine_cam`). Otherwise the one-player box stops working whenever he's high.
- **Where it applies first.** It goes in the one-player Pile-On picture and the one view, driven by the lower kept body so a pair near the ground isn't tilted away from its fight. A split's halves share one pitch, so a tilt for each half needs Rendering to carry a pitch for each pane. Until then the halves stay level.
- **The camera-angle read near the ground** ("hard to tell if the camera is intersecting the ground or what the angle really is") is mostly Rendering's ground material (item 5). The camera could add a small steady tilt near the ground (2 to 3 degrees), which shows the top of the ground. I'd offer it as a separate dial once the new ground is in, because it changes the everyday look and takes sky (5.5 degrees kept only a third of it).
- **Later:** with ground in the picture up to about 20 to 38 body heights, reveal-high's 20 body-height ceiling could rise to match. That would be its own change.

## 5. How it would be checked

- **Rows** in `render/camera/tests/` (high_probe and pile_calm_check):
  - The tilt is 0 below its start.
  - The horizon is in the picture up to the planned height on both planets.
  - The tilt's rate and acceleration stay under their caps, and it adds no violent starts.
  - The one-player box keeps him in it when he's high.
  - With the switch off, the picture is the same as today.
- **The look gate** with Rendering: a side-by-side of a staged climb to 5, 20 and 50 body heights on both planet sizes, and the flash clip in both modes.
- **Cost:** about a day of build and checks, with one Godot run at a time.

## 6. A wider lens up high (the stand-in's question, answered 2026-12-16)

The stand-in asked whether a wider lens up high would keep more ground, since nothing up there is near enough to look bent by it. **It's sound, but it buys no more than a steeper tilt does, and it costs more.**

- **What it buys** (the probe's exact sum):

| | Small planet | Standard planet |
| :--- | ---: | ---: |
| The 30-degree lens, 15-degree tilt: ground to about | 29 body heights | 53 |
| A 45-degree lens, 15-degree tilt: ground to about | 48 | 88 |
| The 30-degree lens, 22.5-degree tilt: ground to about | 48 | 88 |

  So the wider lens is worth about 7.5 more degrees of tilt. With the 45-degree lens the horizon holds at 0.85 to about 30 body heights on the small planet.
- **What it costs.** To keep the fighters at fight size the camera must move from 1,166 to 754 units away. Things in front of or behind them then grow or shrink about 1.5 times as much, and the near ground rushes past faster. Changing the lens in flight while the fighter keeps his size is a dolly zoom: the world swells or shrinks round him, a strong effect that would need its own look gate and a reduced-motion answer. Keeping the distance instead makes the fighters 0.65 times the size (12% of the height down to 7.8%), close to the readable floors.
- **Building it.** The lens is a constant in every camera sum today. Making it change means the frame carries the lens, along with Rendering's near and far planes and the foreground rule: about a day for Camera and Rendering, then the look gate.
- **Advice.** The tilt first, with the cap on Orb's dev key (12, 15 and 22.5 degrees). The 22.5 step gives the same ground as the wider lens. The lens stays a later trial, if at all.
