# The calm camera for two players: a short plan (Camera, 2026-12-12)

For the EP, before anything is built. It replaces "Fix 2" in `pile-on-camera.md`.

## Where two players stand today

Read on 12 runs of 60 s in Orb's build state, two scripted players, the camera as Orb has it (the calm one doesn't act with two):

| | Two players, today | One player, calm |
| :--- | ---: | ---: |
| Direction changes a minute | **115** | 12 |
| Picture travel, screen-widths a minute | **28** | 13 |
| Hard starts a minute (players caused / did nothing) | 8.1 / 1.4 | 65 / 0.9 |
| A player off the picture | 10 ticks, in 4 spells | never |
| Split on screen | **2.0%** of the time | - |
| The split opens or closes | 1.8 a minute, at a median of 1.7 body heights apart sideways | - |
| Flash reading in Rendering's town scene | 4.5 (3.5 and 5 at the standard sizes) | 2 |

- **It's the old camera, with the old camera's fault:** it never stops turning back and forth. That is also what sweeps the pale houses across the picture and fails the flash reading.
- **The split is 2% of the picture.** My first try started with the split, and that's where it went wrong.

## Why the first try failed, as far as I can now tell

1. **Five times the jerk.** It had the fault focus-ease has since fixed: every jump of the aim went through with no limit, and two players give twice the jumps. I haven't proved that this was all of it.
2. **The split flipped 9 times a minute.** Each pane framed its own enemy, and that pushed the split open and shut.
3. **A player off the picture.** The follower started again from rest each time the split opened or closed.

## The plan: one step at a time, stopping as soon as the lines are met

| Step | What | Why in this order |
| :--- | :--- | :--- |
| **1. One view only** | While both are in one picture, the calm follower holds both players in one shared box. Enemies never move it, not even the focus ones. The split stays exactly as it is | It's 98% of the picture, and probably all the flash reading needs |
| **2. The handover** | When the split opens or closes, the follower takes over at the speed the picture already has | Only if step 1 shows a jump there |
| **3. The split ignores the pack** | Only the two players can open or close it | Only if step 1 leaves more than today's 1.8 a minute |
| **4. A calm follower in each pane** | As the first try did | Only if you or Orb ask: it's for 2% of the time |

The lunge choice (Orb's pick) goes in as it is for one player, after step 1.

## Pass lines

- **Flash:** 2.5 or under in Rendering's town scene, at 960 by 540 and 1024 by 768.
- **No player ever off the picture** (today: 10 ticks in 12 minutes).
- **No more hard starts than the one-player camera,** and none of them violent when neither player did anything.
- Direction changes at most a quarter of today's 115.
- The split opens or closes no more than today.
- No enemy blow from an enemy that was never in the picture, for either player.
- One player unchanged, picture for picture.

**If step 1 misses a line, I stop and bring you the numbers** rather than go on to step 2 by habit.

## What it may cost

- With two players the enemies get no say at all, so more of them will be off the picture than today. The "never in the picture" line guards the part that matters.
- Two players far apart in one view make everyone small. The split exists for that, and stays.

## Limits

Scripted players who stay close. Two people may split up far more, so the 2% could be low, and it's the number this plan leans on most. If you have a recorded two-player match, I'll read that first.

## What I need

1. A yes to this order.
2. Rendering's town scene, or their word that they'll take the reading.
3. A recorded two-player match, if there is one.

## Step 1, done and stopped (2026-12-13)

Built with step 2's handover, which it turned out to need. The first version (2026-12-12) didn't pass the look gate: the picture could stay too wide after the players had parted, and the fight parked at the edge. The second fixes both. The figures are in `docs/camera/pending/calm-two/`.

- **Together, it meets every line** I can measure. The flash reading and the look are Rendering's.
- **Split up on purpose, it beats today but misses lines:** a player is still off the picture at times, hard starts are above the one-player camera's, and direction changes are above a quarter of today's.
- **What is left is in the halves of the split** while they open and once they are open. Step 1 leaves those as they are.
- **Step 4 comes next** (the EP, 2026-12-12): a calm follower in each half.

## Step 4, done (2026-12-13)

Built straight after step 1, as every line still missed was in the halves. Split up on purpose, it meets all of them: the figures are in `docs/camera/pending/calm-panes/`. Steps 2 and 3 aren't needed: the handover was built with step 1, and the split opens and closes no more than on main.

**The opening, 2026-12-15.** Rendering's look gate held the second version: in the wander-off clip each half's picture stayed on the one view's wide, low view of the hillside while the split opened, because its calm follower lagged behind a climbing player. Now, while the split opens, each half holds its player's height in his box with no lag, and the opening's own blend does the easing (`CamParams.POC_PANE_OPEN_HOLD`). Across, the half's calm follower works as ever: held there too, a lunge in the opening went straight into the picture. A half's box up and down is 7% of the height, not 20% (`POC_PANE_UP`). Row: `two, the opening`.
