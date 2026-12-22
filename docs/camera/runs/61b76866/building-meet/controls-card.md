# The controls card over the thrown fighter (Camera, 2026-12-22, for UI)

**Most likely already fixed.** The build I filmed was made from commit 9c82b0495 (00:19 on 22 December). UI's change to this rule, 2f1e5b326, came at 03:02, so my build didn't have it. I reported an old fault as a current one. I haven't filmed it on the new code.

## What the capture shows

| | |
| :--- | :--- |
| Capture | `hd_bouncesplit_reduced_after`. The other three `hd_bouncesplit` captures staged the same send |
| Scene | Player one is sent at 1,800 units a second into a low tower and bounces off it at tick 29 (planet 13, touch 1). Ticks are counted from the send; the picture's number is the tick plus 21 |
| Side of the split | The right side, the larger one, which shows player one. The card over them is the right-hand column's, player two's |
| Window | 960 by 540, a web build, Reduce flashing on |
| Control hints | The default, Auto. My staging didn't touch it. The card was up because the match had only just begun (the send is at 2.5 s) |
| Players | Both seats joined as people, so both cards show |

**The ticks:**

1. By tick 14 the card has already moved left, out of the fighter's way.
2. From about tick 22 the fighter is under the card's new place. They bounce at 29 and stay under it until tick 54.
3. At tick 55 the card goes back to its usual place, clear of them.

So it covered them for about 33 ticks, a little over half a second.

## Why, from reading the old code

`_legend_covers` only looked at a body that was inside the card's usual column. Once the fighter left that column, nothing checked the place the card had moved to. It stayed there for `LEGEND_CLEAR_HOLD` (0.6 s, 36 ticks), body or no body.

The new `_legend_covers` checks a moved card's own place on every tick, and cuts it at once if a body is there. From reading it, this case is covered. A row for UI's check, if there isn't one: the card moves aside for a body, then the body leaves the usual column and flies under the moved card.

## The launch line

The scene words are in my scratch copy of the capture hook, so this runs only on that build.

```
node tools/flash/capture-web.mjs --dir <build> --path "/index.html?flashcap=1&meetscene=bouncesplit&meetold=0" --scenario beamduel --seed 77 --reduced --skip 130 --ticks 140 --width 960 --height 540 --out <folder>
```
