# shadow_share_check: the two players meet again (check only)

**Patch:** `shadow-share-scene.patch` (render/tools/shadow_share_check.gd only), on c76f9da05. Rendering, 2026-12-15.

## What failed

CI on e86c642b6, job "Godot headless checks 3 of 3, b", main's data. One row failed:

    FAIL the second view opened 1 times and was up for 1500 frames, 73 of them with a mark just landed and 303 with a tile just stored

This is the scene's coverage row. It wants the second view to open at least twice, so the shadows are also checked on the frames where it opens. The three rows that check the shadows themselves passed: 11,648 shadows exact, one ground for both views, and no reads of the second view's own.

## The cause: a stale scene, not the shadows

The scene's two players are driven blind. They fly apart for four seconds, then the stick turns round for four, and they strike all the way. Whether they met again depended on how the pack moved them.

Game Design's slower pack (f0fe71fb0: speedMul 0.35, 0.3 and 0.35, and a refill after half a second) changed that. Measured every 30 ticks on e86c642b6:

- New pack: the players come no nearer than 2,322 units, so the split never closes.
- Old pack: they meet within about 100 units at tick 420, and the split closes from tick 540 to 840.

Two scratch copies of e86c642b6 settle which commit is the trigger:

| Copy | horde.json and horde.gd | Camera stack | Row |
| :--- | :--- | :--- | :--- |
| e86c642b6 | new | in | FAIL, opened 1 |
| Pile-On bundle rolled back | as at 2dab433f0 | in | ok, opened 2 (as before) |
| camera stack rolled back | new | as at 97d3a3915 | FAIL, same numbers |

So the trigger is the Pile-On speed bundle, and the camera stack plays no part. Its two-player pieces are off in main's data anyway (swing.json `pileOnCalm` false).

A first try that only steered the way in did not help: every press lunges at the nearest pack body and takes the stick. So on the way in the players strike nothing.

## The fix

In the four seconds together, each player steers at the other one's actual place, and presses nothing. The intent is canonical (`SimIntent.canon`).

| Run | Row 1 | Shadows | Verdict |
| :--- | :--- | :--- | :--- |
| main's data (e86c642b6) | opened 3, up 916 frames, 43 marks, 188 tiles | 10,425 exact | 0 failed |
| the old pack's data | opened 3, up 529 frames | 9,793 exact | 0 failed |
| Orb's full state (`node tools/orb-state.mjs`, pileOnCalm on, the whole camera stack) | opened 3, up 907 frames | 10,586 exact | 0 failed |
| `--negative-control` on main's data | ok | 10,419 not the view's own | exactly 1 failed, as the header says it must |

No other check changes, and nothing the player sees changes.
