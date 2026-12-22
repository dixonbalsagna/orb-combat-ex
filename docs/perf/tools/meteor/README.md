# The first meteor, timed (the route for Rendering's A-RENDER-08)

Performance and Platform, 2026-12-02, for the EP. The 1 November route (`preplay/preplay-read.mjs` with `meteor-scene.json` on the real page, `?go=1`) no longer reaches a match: the page stops at the start menu. **This replaces it for a meteor:** a staged scene on the capture hook, the method the first clash was timed with, so no menu is on the way. Scratch trees only; no line outside `docs/perf/` changes.

## The scene

`hook-meteor.mjs` adds `meteor` to the capture hook. Both fighters start at tier 4, the rival stands idle 80 units east, and player one holds the heavy (the pad's east button) from tick 200 for 60 ticks. The match's first full heavy at tier 4 is the meteor.

Headless on 1cdfe064 (`meteor_check.gd`): **sent at tick 265, trail first drawn at tick 272, lands (crater) at tick 643.**

## Run it

```
node docs/perf/tools/meteor/prepare.mjs --out <scratch> --rev <commit> --patch <the patch under test> --template <web template zip>
node docs/perf/tools/look-cost/build.mjs --out <scratch> --rev <commit> --prev <commit>
node docs/perf/tools/frame-bench.mjs --site <scratch>/prev/build/site --scene meteor --reduced --warm 120 --ticks 900 --mark meteor_first --save-rtt --label main --out <scratch>/main.json
node docs/perf/tools/frame-bench.mjs --site <scratch>/head/build/site --scene meteor --reduced --warm 120 --ticks 900 --mark meteor_first --save-rtt --label patch --out <scratch>/patch.json
```

`prev` is the commit alone, `head` the commit with the patch. `--mark meteor_first` prints the frame where the trail is first drawn, the worst frame in the 90 ticks after it, the median and both limits. The rule: the first use's frame, alone or together with the frame before it, costs no more than one median frame plus 4 ms, or two median frames plus 4 ms; either holding is a pass (`result.mark.pass`). `result.mark.frames` holds each frame's time, view time and events around it.

## Tried

One run on main in the browser (2026-12-02, card): straight into the match, the trail's first frame found at tick 271. **The PC was busy, so the run is invalid and no timing is taken from it.** The match's loading uses frames before tick 0 (about 180 of them), which is why `--ticks` is 900: it reaches the landing.

## Limits

- **The hook's start is not a person's start.** The capture hook warms shaders with `RenderWarmup` (the same list), not behind the notice as the staged boot does. The first-clash reading has the same limit.
- The scene is staged (tier, places). It reads the meteor's own first use, not a match in which other effects came first.
- The trail can also be drawn by a fast flight; here nothing draws it before tick 272.
- A run is valid only by the load rule; take the reading in a quiet window.
