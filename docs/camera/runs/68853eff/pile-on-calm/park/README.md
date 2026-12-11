# pile-on-calm: a calm camera for a one-player Pile-On (Camera, 2026-12-11)

Fix 1 of `docs/camera/pile-on-camera.md`, with the six changes of the stand-in's review (`docs/ep/reviews/pile-on-camera-plan-review.md`) that the EP accepted. The diagnosis is in `docs/camera/runs/4d67dcd6/pile-on-diagnosis/`. Built on main 68853effa. It is render only and changes no sim file, so the golden can't move.

**Switch.** `data/camera/swing.json` pieces.`pileOnCalm`, off on main. Orb's build turns it on with the trial row in `grant-tools-trial-row.patch`. It acts only in a Pile-On with one player in it. A 1v1 and a two-player Pile-On are the same picture with it on as off, every tick (the check's `inert` rows). Fix 2, two players, is not in this park; see "Two players" below.

## What it does

1. **Who is framed.** Your fighter and one focus enemy, nobody else:
   - **The focus** is the enemy your blows go to: your kept target when you have one, else the body a face press would pick (`DirHorde.wouldPick`, as the target frame reads it). You keep it while it is in the fight within 12 body heights.
   - **A target you take** is your own change, taken at once and eased.
   - **With no target,** another pick takes over after it has been the pick for half a second.
   - **A focus that leaves the fight** hands over at once. The still zone holds the picture where it was, so the knock-out is seen.
   - **Every other enemy** has no weight for the size or the centre. They are seen when they fit and never chased.
   - **One exception:** a wind-up at you that begins outside the picture brings that enemy in, through the same follower, until the blow is over.
2. **A still zone.** The picture doesn't move while your chest stays in the still box (0.38 to 0.62 of the width, 0.55 to 0.82 of the height) and the focus in the keep box (0.10 to 0.90, 0.12 to 0.88). When one of you leaves your box, the picture moves only far enough to bring you back to its edge, you first.
   - Why the still box sits 55 to 82% down: your fighter is drawn at 70% (the fighter plane, `PLANE_Y`), and the box keeps more room above you than below. Enemies come at you from above as often as level, and the ground is below.
3. **One eased follower.** Every move of the picture goes through it:
   - critically damped (`POC_OMEGA`), so it never overshoots and turns back;
   - it brakes in time, keeps pace with your own speed, and its acceleration is capped (`POC_ACC`);
   - it gives more only when a kept body is near the edge, and never lets you off the picture;
   - the picture's momentum stage is off while it runs. That stage let you off the picture for 1 to 6 ticks a run.
4. **The zoom is earned.**
   - It goes out only when you and the focus can't keep to your boxes, and never below the one-on-one readable size (`R_READ`); past that, the focus leaves the picture.
   - It comes in only after 5 s of room.
   - It is never faster than a fifth a second, except at the edge.
5. **The blow push is rationed.** Only your own big blows, your launches, and your focus being launched get a push, at most one every 10 s. Each push is a zoom in and out, and in a pile the blows never stop.

## Results (`results.txt` has every run)

**The proof (main's data, the switch off):**
- every camera check passes, with the new `pile_calm_check` at 31 rows, and the split sweep. Its wind-up row: over the three gate runs the exception fired 0.5 times a minute;
- 26/26 gates;
- the golden is the same as main;
- horde_check 226/0;
- with the switch off, every drawn camera value of every tick is the same as main's rig (seeds 1000 to 1002);
- a 1v1 and a two-player Pile-On are the same picture with the switch on as off.

**Before → after:** single-player Pile-On, the gates' pad, six 60 s runs, Reduce flashing on.

| | Switch off | Switch on | The stand-in's line |
| :--- | ---: | ---: | :--- |
| Who is framed changes, a minute (any body crossing half weight) | 138 | 3.3 | |
| 1. Focus changes that move the picture, a minute | n/a | **0** (none within 2 s) | at most 6, never two in 2 s: **pass** |
| 5. Drift turns in the worst 10 s (not counting turns right after you turn round) | 11.3 avg, 16 worst | **2.7 avg, 3 worst** | at most 4: **pass** |
| 6. Zoom change in the worst second | 40% avg, 59% worst | **5% avg, 19% worst** | at most 20%: **pass** |
| 6. Zoom turns in the worst 10 s | 23.3 avg, 28 worst | **1.8 avg, 2 worst** | at most 2: **pass** |
| 4. In the middle 70% by 75% / off the picture | 99.7% / 0 | 99.1% / 0 | 98%, never off: **pass** |
| 3. Your fighter moving over a quarter width in a second | 0.7% of the time (at most 0.4) | 2.1% (at most 0.4) | never: **fails, by design** (see below) |
| 9. Cuts | 0 | 0 | none: **pass** |
| 10. A wind-up at you begun outside the picture | 0 | 0.5 a run (at most 1) | none: **fails** (see below) |
| The wind-up exception firing | n/a | 2.0 a minute (4 in one 60 s run; the check's three-run total below) | at most 2 |
| Comfort: the picture still | 13.4% | **27.2%** | (new) |
| 5 s in the boxes, then the picture pans | 16.8 ticks a run | **0** | none: **pass** |
| Sideways reversals, a minute (each tick's sign) | 300 | 39 | |
| Zoom reversals, a minute | 147 | 0.2 | |
| Speed, widths a second | 0.5 | 0.2 | |
| Acceleration / jerk (rms) | 17.0 / 1,033 | 8.8 / 639 | |

**The stand-and-fight player** (three runs) gives the same picture, more clearly. Before → after:
- sideways reversals 303 → 23 a minute;
- zoom reversals 121 → 0 a minute;
- still 14% → 34% of the time;
- 5-second still-rule breaks 116 → 0 a run;
- drift turns in the worst 10 s 11 → 1.7.

**With the kept target on** (six runs, as Orb's next build):
- **Line 7:** your target is in the picture 99.4 to 99.5% of the time it is within 30 bh (99.7% with the switch off).
- **Line 6 passes** (2 zoom turns at worst, 20% at worst), and the 5-second still row breaks 0 times (43 a run with the switch off).
- **Line 1 doesn't apply here.** Focus changes that move the picture run at 7 to 11 a minute, but every one follows the pad taking a new target. The pad re-targets about 95 times a minute, and each is the player's own change, eased by the follower (line 2).
- **Line 2** (start to settle at least 0.4 s) could be timed only a few times, because the pad's next target comes before the picture settles. Those took 0.15 to 1.3 s.
- **Line 5** reached 5 turns in the worst 10 s of two runs of six, against 18 to 23 with the switch off.
- **Line 8** (the ring tilting on a target change): no swing started in any Pile-On run, with or without the switch.

**Line 3 fails by design.** With a still zone, your fighter moves inside the middle box instead of the world moving round them. A dash then carries them up to half a width across the screen in a second. I recommend reading line 3 as the world's motion, which lines 5 and 6 already count, or relaxing it to 0.5 of the width outside dashes.

**Line 10 needs the sim.** Today's picture holds every enemy in reach, so no wind-up begins outside it. The calm picture holds you and your focus, so a few do (0.7 a run). The exception brings each one in, eased. The answer that needs no camera move is the stand-in's "enemies only wind up where you can see them" on Encounter's side.

**The ground you knock enemies into** (craters made by the fight, the sim's `crater` event): only 2 to 9 a run, and few are in the picture either way (0.3 a run off, 0.2 on; 0.7 and 0.3 to 0.7 with the kept target on). The picture doesn't chase a launched enemy with or without the switch. That's the knockback strip's job (plan fix 5).

**Simulation's Pile-On read** (`horde_view_read`, a long reading tool, not in CI) with the switch on fails its own rule that no pack body in reach is out of every picture more than 15 ticks:
- in all 6 one-player runs, for 23 to 54 ticks (phase 2, in the fight but not winding up);
- in one run where a second pad joins, a body winding up was out for 18 ticks before the wind-up exception's eased join brought it in.

The pack in reach is in the picture 98.0% of the time against 100% with the switch off. That is the new rule working as asked: other enemies are seen if they fit and never chased. With the switch on, the read's rule should apply to the focus and to wind-ups only, perhaps with a longer allowance for a wind-up's eased join. That is Simulation's file, so it is under NEEDS.

## The look pair (`docs/camera/img/default-view-stack/pile-on-calm/`, git-ignored: it shows fighters)

Recorded on 7795cf63c, before Simulation's fodder-3 change (the numbers above are on the newer HEAD). Two web builds of the park's tree, the same except the switch:
- Pile-On on and the kept target on in both (as Orb's next build);
- the scratch Pile-On scene: seat 0 stands and fights (`scratch-pile-scene.diff.txt`, not part of the patch);
- ticks 300 to 690 every 3, in both flash modes.

**The halves differ on all 131 pictures in both modes** (from 10% to 37% of the pixels). The pack is already in the fight at tick 300, so the rule acts throughout. The `inert` rows show the switch changes nothing where it doesn't act.

**How much the screen moves**, measured as the mean change between pictures 3 ticks apart (grey levels, 0 to 255):

| Mode | Switch off | Switch on |
| :--- | :--- | :--- |
| Reduced flashing | 3.86, and 4 of 130 pictures nearly still | **1.75**, and **33** nearly still |
| Normal | 3.88, and 4 nearly still | **1.76**, and **32** nearly still |

**The collapse flash clip reads the same on both builds:** normal 4 and reduced 4.5. Both are over the 2.5 gate, as main's locked-mode collapse clip already was. Both builds have the horde on in their data, so this collapse clip isn't the standard 1v1 one. In a 1v1 the switch is inert.

**Stills:** `reduced-tick360.png`, `normal-tick540.png` and six more per mode, plus a GIF per mode.

## Two players (fix 2)

Not in this park. A first try at two players made two-player Pile-On worse:
- each pane framed only its own focus;
- the one view kept two seats in their keep boxes.

Over three runs:
- the jerk was five times higher (4,833 rms against 981);
- the player was off the picture about 10 ticks a run;
- the split flipped 9 times a minute against 2 with the switch off.

The follower and the split's own opening and closing fight each other. Fix 2 needs the split decision to read the seats only first, then a follower per pane. So the switch leaves two players exactly as main (the `inert` row). **Orb's build page should say the calm camera is single-player only.** Fix 2 is its own window, next if the EP wants it.

## What it doesn't do yet

- The settings named in the plan (look where you fly, Camera motion Steady/Standard/Lively) are fix 3 and not here.
- Measured on the gates' pad and a stand-and-fight script, not a person. Both thrash with the switch off and are calm with it on.
- Waves 1 and 2 in 60 s runs, not three minutes at waves 3 to 4.

## Files

| File | What | sha1 |
| :--- | :--- | :--- |
| `pile-on-calm.patch` | Camera's: `render/camera/split_rig.gd`, `render/camera/camera_params.gd` (the `POC_` numbers), the new `render/camera/tests/pile_calm_check.gd`, and `data/camera/swing.json` (the switch, off) | 3b70b237580dd5f800aa85c66760de70bdbe3c10 |
| `grant-tools-schema.patch` | Tools': `tools/schemas/camera-swing.schema.json` takes `pileOnCalm` (the data's shape changes in the same commit) | fad24d127983ae47d298e3d9d245857e7dcead3a |
| `grant-tools-trial-row.patch` | Tools': `tools/trial-switches.json`, the `pile_on_calm` row, so Orb's build can turn it on | 01160cadc44296e5fb6e0fd58317170ba8ad75d1 |
| `grant-netcode-trial.patch` | Netcode's: `net/tools/trial.gd` lists `pile_on_calm` as not a sim switch (render only), as it lists `reduced_pan_cap` | 480c74b0ab88b7b9d0ed37ac8e251bf638bb2b1f |
| `scratch-pile-scene.diff.txt` | The look pair's scratch Pile-On scene in `render/tools/flash_capture.gd`. A record, not to land | |
| `results.txt` | Every number above, and every run's lines | |
| `probe-*.txt` | The scratch probes and scripts: `pile_probe.gd`, `hvr_calm.gd`, the recorder, the compose and motion scripts, the batch and proof scripts | |

- All four patches apply with `git -c core.autocrlf=false apply` to main 68853effa, and the results match the proven tree. The numbers were measured on 01005e31a; the only later changes are World's pack landing (behind an off switch) and Netcode's `trial.gd` (the grant still applies).
- `node tools/trial-switches.mjs --check` with both grants: 17 rows fit and Netcode's trial setup knows each.
