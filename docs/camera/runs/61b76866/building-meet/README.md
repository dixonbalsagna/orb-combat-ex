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

The patch has two halves: the landscape lean, and the camera noticing building hits. **Both have passed the look gate, each in a scene where the camera's printed state proves the changed code ran.**

**The lean.** A duel staged so the landscape shot runs: the camera starts where the fight is staged, and the body is sent into a low tower. Captured in the game on 9c82b0495 with net-launch, 960 x 540, 200 frames, before and after at the same ticks, Reduce flashing on and off. The camera's state was printed on every tick:

| | Before | After |
| :--- | ---: | ---: |
| The body bounces (ticks after the send) | 29 | 29 |
| The landscape shot is on | 30 to 160 | 30 to 160 |
| Ticks where the changed line gives a different answer | 32 | 28 |
| Hardest change in one tick, in screen widths | **0.0498** at tick 66 | **0.0062** at tick 69 |
| Where the sender goes, across 960 pixels | 71 to 210 in 4 ticks, then back | 71 to 132 over 8 ticks |

All 4 captures pass the flash reading at both scales, and nothing looks worse in the stills. Before is without either half, after is with both.

**The earlier pictures.** The same bounce was captured first with the camera starting elsewhere (960 x 540 and 1280 x 720), and a Pile-On body going through a house (960 x 540). All 12 captures pass the flash reading. In the duel the landscape shot had started 45 ticks before the send and was easing out, at 0.42 strength, when the picture swung, so it overshot by only 8 pixels of 1280. The Pile-On pair is identical in all 200 frames.

**The building-hit half.** It acts only when a body has a view of its own, in a one-on-one: a split pane, or a shot that follows one fighter. None of the pairs above shows that. So a body was sent through a row of houses at 4,200 units a second, on the thrown player's own full view, once as a player against the computer on one PC, and once with the camera set as a network match sets it. 960 x 540, 140 frames, Reduce flashing on and off; before has the lean only, after has both halves:

| | Before | After |
| :--- | ---: | ---: |
| The body goes through (ticks after the send) | 11 and 17 | 11 and 17 |
| The zoom push acts | Never | Ticks 11 to 48, asking for up to 4.4% closer |
| How much closer the picture gets | - | 1.6% at most, at tick 36, eased in and out |
| Hardest change in one tick after the hit, in screen widths | 0.0086 | 0.0090 |
| Ticks the body is out of the picture | 0 | 0 |

All 8 captures pass the flash reading at both scales, and nothing looks worse in the stills. The send itself is the hardest change in both, 0.022 at tick 5. A body that bounces or sticks takes the same push by the same code, but hasn't been captured in its own view.

**It never acts in a Pile-On over a network,** from the code. An enemy you send is ignored, because only the two players' bodies are read. When you're the body, the zoom push is off in a Pile-On, and the three things left have nothing to act on.

## What the patch changes

| Fault | Cause | Fix |
| :--- | :--- | :--- |
| **After a bounce the picture swung away and snapped back,** a tenth of the width in three ticks | The landscape shot leans toward a landmark. When the readable-size rule came back it cut that lean in one tick, for a zoom the picture hadn't reached. In the staged bounce the rule let go because the ground gave way under the fallen body: it dropped 31 units in a tick, and the camera took that for speed. Nothing in it needs a building, so any duel could show it | The lean goes by the zoom the picture has, so it goes back as the zoom comes in |
| **The camera didn't see the new hits** | The meeting's `building_hit` names the body in `actor`. The rig read only `victim`, the old field, so the shot that waits for an impact never got one, and the lead toward the building was never let go | The rig reads the meeting's own fields. Through, stuck and bounced count as impacts; a glance and a stop don't. The small push goes by the body's speed. Never in a Pile-On, so a partner's hit can't move your picture, and never with Reduce motion |

No new cut, fade or blur. With the meeting off, only the landscape lean changes.

## Still owed

1. **A stuck body in its own view hasn't been seen as a picture yet,** only as a staged reading. A bounce and the "Hold" launch camera now have been (results.txt, section 15):
   - **A bounce in its own view passes.** On the player's own PC the picture is the same with and without the change. In a split the thrown side comes at most 1.3% closer (tick 49), and no jolt is added. All 8 captures pass the flash check.
   - **"Hold" stays as it is: the cut comes at the first building.** A change was tried in scratch, so that going through a building wouldn't end the hold, and it's withdrawn. Today's cut shows the whole smash. The changed one showed the sender standing alone while five houses broke out of sight, and it failed the flash check in one of four readings (3.5, over 3, Reduce flashing on). The reason given for it was wrong too: today's cut lasts long enough to show the end of the flight in 11 of the 13 sends where the two differ.
2. **If the solid walls ever come on:** a short rush beside a tower could lift a player onto its roof in one tick, up to 15,558 units (`building_meet_read.gd -- --over`). With the walls off it can't happen, as a fighter's own rush passes buildings. Encounter's to fix, Camera's to read again.

## Left as it is

- **On your own screen in a duel, a rival you send far leaves your picture.** That's the network rule: your picture stays on you.
- The jump at the start of a very fast send over a network is fixed separately, and has landed: `docs/camera/runs/f5fe2218/net-launch`.

## Files

- `building-meet.patch`: `render/camera/split_rig.gd`, `render/camera/camera_params.gd`, and the reading `render/camera/tests/building_meet_read.gd` (new, not a check; `--nowalls` for this build).
- `results.txt`: the readings and the checks. Sections 1 to 5 had the walls on, 6 onward have them off.
