# swing-poc-still: in a Pile-On's calm picture the player keeps his place through a swing (Camera, 2026-12-17)

This fixes the rest swing's calm rows. Encounter's rest swing (3acad3ca8, switch off on main) turns the way you fly once in each rest between waves. Game Design's rule for it (rulings 2026-12-15, section 1.1): the player keeps their place and the world wheels round them. With the swing on, pile_calm_check failed its "still" rows: the picture panned on 50 to 84 ticks after 5 s in the boxes (gates 1000 to 1002), and the player sat about 80 px lower while the line turned.

**What Orb would see:** in a Pile-On rest, the world wheels round you and the picture doesn't dip or lean. No landscape shot follows, because the swing has already shown the new ground.

Files: `swing-poc-still.patch` (camera_params.gd, split_rig.gd; applies to main fcced3040), `results.txt`, and three stills in `docs/camera/img/swing-poc-still/`.

## What was wrong, two parts

1. **The swing's own shot.** A swing of 18 ticks or more gets a shot: a low angle of -4 to -6 degrees and a lean of 4% of the width. In the calm picture any shot's pitch switches off the up-down box ("the height is the shot's"), so the player went from 0.55 of the height to about 0.70. That's the 80 px.
2. **A landscape shot after it.** The swing turns landmarks and new biomes into view. The scape rule waits for them, and is meant to give no landscape shot straight after a swing ("the swing has shown the ground"). But its gap after a swing is 3 s and its window is 4 s, so the shot fired about 3 s after each swing, with its own -4 degree angle and a 15% lean.

## What changes (switch `CamParams.SWING_POC_STILL`, on)

Only in a Pile-On's calm picture (`pile_calm` and a horde match), with one player or two:
- a swing makes no shot of its own: no low angle, no lean;
- ground and landmarks it turns into view (while it runs, and 3 s after) are taken as shown, and a landscape shot already waiting is dropped.

Duels are unchanged. A Pile-On's other shots are unchanged.

## Checks (main 649279c16 with the rest swing switched on in scratch)

- **Orb's state** (the held trial row `grant-tools-trial-row.patch` and `grant-netcode.patch`, then tools/orb-state.mjs):
  - pile_calm_check 3 of 66 failed before, **66 of 66 pass** after;
  - target_frame_check 36 of 36.
- **Main's data** with `rest.swing.enabled` set true:
  - pile_calm_check 4 failed before, 1 after;
  - target_frame_check 36 of 36.
  - Gate 1000's "still" row went from 80 panned ticks (54 with the swing's shot alone taken out) to 0.
- **Open, main's data only:** "two, split up: violent with both idle 3". Traced in seed 1005 at tick 1653, just after a rest:
  - the left half's camera steps about 13 px in one tick, with the player still and no swing running;
  - the calm half's own camera, the divider and every condition that switches the calm half on stay smooth, so something applied after it moves the frame for that tick;
  - it doesn't happen with the swing off.
  - On main the swing is off by default, and in Orb's state, where it will be on, every row passes. I'll keep tracing it as a follow-up.
- **The look gate** (Orb's state, the rest swing on, pileon1 seed 12345, ticks 1951 to 2250, reduced): before and after the fix the pictures are identical until the swing, and differ from about tick 2060, by 22 to 64% of the picture. Through the swing the player holds his calm place (his chest at about 0.57 of the height at tick 2120, against 0.72 with the swing's shot) while the world wheels round him: `docs/camera/img/swing-poc-still/rest-before-after-t2060, t2120, t2180.png` (left before, right after).
