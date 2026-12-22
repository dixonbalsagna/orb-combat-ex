# building-meet: what the picture does when a body meets a building (Camera, final version 2026-12-22)

For the EP. **For the build where bodies meet buildings with the solid walls off** (the `meet` trial row, main 9c82b0495). The patch applies there and on top of net-launch, which has landed since. The readings have Reduce flashing on; the pictures were taken with it on and off.

## The answer

**The camera is ready for it once this patch is in.** Going through, bouncing, sticking or stopping at a building is as smooth as an ordinary send.

| What happens | Duel | Pile-On (staged) |
| :--- | ---: | ---: |
| Through a building | 0.007 | 0.009 |
| Through, sent very fast | 0.025 (0.036 with no building there) | Not staged |
| Bounces off | 0.006 to 0.007 (off a low tower, **0.050 before the patch**) | 0.006 |
| Sticks in one | 0.007 | 0.005 |
| Stops at a face | 0.007 | Not staged |
| *A send in the open, for scale* | *0.006* | *0.006* |

The numbers are the hardest change in the picture's movement in one tick, in screen widths, read from the camera's code without drawing the game. With the walls on, the same duel rows read the same.

**In a played Pile-On** (two players, touch 3, 5 minutes, player one's own PC): 85 meetings, all of them enemies' bodies: 45 bounces, 39 glances, 1 through. The hardest change within half a second of one was 0.009. Player one was never out of the picture. The match's harder jolts weren't buildings: `docs/camera/pending/lunge-follow`.

**Not seen:** a glance as its own staged row (that send stopped at the face instead), and a meeting on a roof. The played match and the checks below did have glances.

## Which checks saw a body hit a building

All 21 of Camera's checks passed with the meeting on and the walls off. **In 18 of them no body met a building,** so those show only that nothing else broke. These three did:

| Check | Meetings | What they were |
| :--- | ---: | :--- |
| `chase_rush_check` | 2 | One send: a glance, then through |
| `reduced_pan_cap_check` | 8 | The same send played four times: 4 glances, 4 through |
| `swing_fight_check` | 4 | One match played twice: 2 through, 2 stops |

So the checks cover three different moments. The evidence for the rest is the staged rows and the 85 played meetings. `results.txt` has the count for every check.

The 21 ran on main 2d8cf615f with Simulation's three patches, before they landed. On 9c82b0495, where they had landed, I ran the staged rows and these three checks again: the same results and the same counts. The table at the top holds for both.

## The pictures (the look gate)

**These pictures don't prove the landscape lean change.** Nothing recorded whether the landscape shot was running when they were taken, so they can only be counted for the other half, the camera noticing building hits. The lean has its own look gate, with the camera's state printed in each capture.

Captured in the game on 9c82b0495 with net-launch, before and after this patch, at the same ticks, 200 frames each.

| Scene | What you see | Flash readings |
| :--- | :--- | :--- |
| **Duel, bounced off a low tower** (960 x 540 and 1280 x 720, Reduce flashing on and off) | Before, the picture runs about 8 pixels of 1280 too far and comes back over three ticks. After, it settles in one move | All 8 captures pass at both scales |
| **Pile-On, sent through a house** (960 x 540, on and off) | The same picture in every frame compared, as intended | All 4 pass at both scales |

**The pictures show a much smaller fault than the reading does.** Read from the camera's code, that same bounce swings the picture by 0.05 of its width a tick for three ticks. In the captured game it overshoots by under 0.01 in all. The two agree up to the hit and part soon after it, and I don't know why yet. So take 0.050 as the worst the camera's code can do there, not as something seen on screen. The patch is no worse in any pair.

## What the patch changes

| Fault | Cause | Fix |
| :--- | :--- | :--- |
| **After a bounce the picture swung away and snapped back,** a tenth of the width in three ticks | The landscape shot leans toward a landmark. When the readable-size rule came back it cut that lean in one tick, for a zoom the picture hadn't reached. In the staged bounce the rule let go because the ground gave way under the fallen body: it dropped 31 units in a tick, and the camera took that for speed. Nothing in it needs a building, so any duel could show it | The lean goes by the zoom the picture has, so it goes back as the zoom comes in |
| **The camera didn't see the new hits** | The meeting's `building_hit` names the body in `actor`. The rig read only `victim`, the old field, so the shot that waits for an impact never got one, and the lead toward the building was never let go | The rig reads the meeting's own fields. Through, stuck and bounced count as impacts; a glance and a stop don't. The small push goes by the body's speed. Never in a Pile-On, so a partner's hit can't move your picture, and never with Reduce motion |

No new cut, fade or blur. With the meeting off, only the landscape lean changes.

## Still owed

1. **Why the game's picture swings less than the reading.** Camera's to find, after the copy. It doesn't hold this patch up.
2. **If the solid walls ever come on:** a short rush beside a tower could lift a player onto its roof in one tick, up to 15,558 units (`building_meet_read.gd -- --over`). With the walls off it can't happen, as a fighter's own rush passes buildings. Encounter's to fix, Camera's to read again.

## Left as it is

- **On your own screen in a duel, a rival you send far leaves your picture.** That's the network rule: your picture stays on you.
- The jump at the start of a very fast send over a network is fixed separately, and has landed: `docs/camera/runs/f5fe2218/net-launch`.

## Files

- `building-meet.patch`: `render/camera/split_rig.gd`, `render/camera/camera_params.gd`, and the reading `render/camera/tests/building_meet_read.gd` (new, not a check; `--nowalls` for this build).
- `results.txt`: the readings and the checks. Sections 1 to 5 had the walls on, 6 onward have them off.
