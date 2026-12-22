# net-launch: a very fast send no longer jumps over a network (Camera, 2026-12-22)

For the EP. It applies to main 9c82b0495, alone or on top of building-meet.

## The answer

In a duel over a network, when player two was sent very fast (4,200 units a second), the picture on their own PC jumped a quarter of the screen in one tick. With the patch it starts as smoothly as it does on one PC.

| That send, in screen widths | Before | After | On one PC |
| :--- | ---: | ---: | ---: |
| **On the sent player's PC** | 0.249 | **0.022** | 0.022 |
| **On the sender's PC** | 0.074 | **0.035 to 0.039** | 0.025 to 0.036 |

- The numbers are the hardest change in the picture's movement in one tick. An ordinary send reads 0.006.
- **One PC is untouched:** in all the staged sends, beside a building and in the open, the one-PC rows are the same before and after.
- Slower sends over a network are the same or a little smoother.
- **In a Pile-On nothing changes:** the picture is the same on every tick of a one-minute match, on each player's own PC.

**The pictures** (that send, on player two's PC, Reduce flashing on, at 960 x 540 and 1024 x 768): before, on the tick of the send, the whole view lurches and both fighters jump about a sixth of the screen to the right, then it slides back over the next three ticks. After, only the sent body moves off. The sent player gets close to the right edge about eight ticks in, but stays in the picture in both. All eight flash readings pass, and none is worse after than before. The pair was taken with Reduce flashing on only.

## The three causes

A launch shot takes over the picture for a moment, then hands it back. In a network match your PC always shows one picture, and three steps of that handover didn't expect it:

1. **Whose speed it read.** The one picture took its speed from player one, even when player two was the one flying.
2. **Who it eased for.** The gentle start was only for a shot of the other fighter, so your own launch began at full speed.
3. **How it let go.** As the shot ended, the place it held on the screen was dropped in one tick. It now eases to the middle.

## What the patch changes

`render/camera/split_rig.gd`, only in a network match (`net_seat`). One variable, `net_launch_ease`, is on by default, and the reading turns it off for the "before". There is no new cut, fade or blur.

`render/camera/tests/net_launch_read.gd` is the reading (new, not a check).

## Files

- `net-launch.patch`
- `results.txt`: every row, and the capture pair with its flash readings.
