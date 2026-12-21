# Park: the Windows reading's pattern for Orb's state, a probe to tune it, and a long span (the EP's decision (b), 2026-12-21)

Tools. `windows-read-pattern.patch` (sha1 599b69bc), applies to d681c9dcd with `git -c core.autocrlf=false apply --whitespace=nowarn`. Frozen once reported. Read with `friend-orbs-state` (the friend list now carries Orb's state; the pattern needs it).

## Why the first reading showed none of the moments

Run 50869956791 found the juggle, charge, beam and slam "NOT SEEN" because the friend's old switch list had them OFF (`horde.json` juggle, charge, beams, knock, toughByWave, all false). The pattern was not the problem. Orb's state (`friend-orbs-state`) turns them on; the pattern was also a flyer, not a fighter, so it is rebuilt.

## What is in it

- `tools/first-run/key-pattern.json`: the pattern as data (ops over the driver's key names): fly on, fight (lights, a heavy, the down strike), two held right-arrow strikes (the charge ladder), three short Q-and-arrow holds (the beam; a longer hold is spoiled by any hit). `runner-program-read.ps1` plays it op by op (`Play-Ops`; the intro once, the body each time) from its own folder; the key table (`$KEYS`, F9 included for the one end-of-run press) is unchanged and `Vk` still refuses any other key.
- `tools/first-run/pattern_probe.gd` + `pattern-timeline.mjs`: the headless probe that tuned it. It plays the pattern's keys through the real input path of the real game scene (a frame is a tick in the program's recording) in a scratch tree in Orb's state, and prints the first tick and the count of every cue. 18,500 ticks take about 15 minutes; a runner hour per try was the alternative.
- The driver prints the disk it has before it starts; the workflow takes `frames` up to 45,000 (the step may run 300 minutes, the script is capped at 15,000 s, the job 355); `friend-program-read-selftest` 44 checks (new: the pattern uses only table keys, never F9, Enter or Escape, its timeline is balanced and covers 18,000 ticks).

## The probe's result for the final pattern (18,500 ticks, Orb's state, seed 12345, one player)

| Moment (RL-463) | Reached? |
| :-- | :-- |
| juggle | yes: 216 sends from tick 316 (72 breaks) |
| charge to full | yes, from about tick 11,000: four releases at level 3 (the third stage needs the fighter's power, which climbs about 0.008 a tick on its own, and a 46-tick hold no hit spoils; 11 releases at level 2, 9 at 0 before that) |
| beam | yes: 35 fired from tick 626 (6 outcomes, all MISS in the probe) |
| slam | yes: 13 from tick 1,861 |
| crater | yes: from tick 1,861 |
| building hit | **no**: `building_hit` is a launched body striking a building; 8 launches in 18,500 ticks and none into a building (beams damaged buildings from tick 11,172, 21 fell: `building_stage`, `building_fall`). More heavy blows did not help (4 launches). The first reading's old pattern did see one (tick 3,281), by chance. |
| body kinds | fodder yes, bruiser yes (6, from the second wave at tick 9,385); **speedster no** (a later wave) |

So a 20,000-frame run is expected to find: building hit and speedster missing (findings under RL-463's rule, until a pattern or the 45,000-frame backstop run reaches them). A real run is the test: the probe is a one-player match in a scratch tree, and the program's own start-up (menus, how-to) differs.

## Chunking: not built, and why

The EP asked me to look at chunking the span. The pictures are 0.26 MB each: 20,000 frames is about 5 GB and the analyser took 563 s for 5,858 frames, so 20,000 is about 35 minutes: both fit a hosted job. 45,000 frames (the 43,200-tick backstop) is about 12 GB and 75 minutes: it fits the 355-minute job if the disk is there; the run now prints the free space first. The analyser needs consecutive frames, so deleting pictures as it goes would need a separate reader process (kept out of the driver so that the driver stays RL-449's key presser). I will build that only if the first 45,000-frame run does not fit.

## Needs

- Legal: RL-463's building hit and speedster body will be findings of a 20,000-frame run unless it is read as building damage (`building_stage`/`building_fall` are seen). Say if the list should name them differently.
- EP: land with `friend-orbs-state`; then I dispatch one run at 20,000 frames (about 2 hours 10 minutes).
