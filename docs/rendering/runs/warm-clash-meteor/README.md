# warm-clash-meteor: the boot warm-up names the clash, meteor-trail and blast-head shaders (A-RENDER-08)

**RETIRED 2026-12-20: already on main** (`ae3401995`).

Rendering, 2026-12-01, the EP's brief: Production's next jobs, Rendering job 1.

`warm-clash-meteor.patch` (18 lines, sha1 c1d60cd7) touches one file, `render/core/warmup.gd`. It adds six entries to `RenderWarmup.SHADERS`, VFX's shaders, each drawn once at boot behind the notice:

| Shader | Kind |
| :--- | :--- |
| `clash_air.gdshader` | mesh |
| `clash_air_lite.gdshader` | mesh |
| `clash_glow.gdshader` | mesh |
| `meteor.gdshader` | mesh |
| `energy_head.gdshader` | multimesh |
| `struggle_trial.gdshader` | multimesh |

The staged boot (`boot.gd compile`) reads the same list, so both kinds of start compile them.

It changes nothing anyone sees: the warm-up draws into its own unseen viewport. The sim is untouched.

## Why these

A first-draw probe (the game's own main through Tools' capture hook, headless, on main eed10810) lists each shader first visible in a pane, by tick:
- **The clash scene, Reduce on:** the first clash at tick 141 draws `clash_air` (full) and `clash_glow` for the first time. Neither is on the warm-up list.
- **The full air material** is set on its node only at a clash (`clash_view.gd`). So the staged boot's sweep of the panes never meets it, and nothing calls `ClashView.warm_materials()`.
- **The meteor trail** (on by default since GW1a) draws on an empty mesh until a fighter burns, so its program can link at the first meteor.
- **The energy heads** (blasts, charged shots, travelling beams) and **the struggle trial** draw only behind trial switches on main, so they're on the list for the builds that turn them on.

No meteor happened in the capture hook's AI, launch, ring or collapse scenes (up to 4,000 ticks). The first meteor is measured on the real page with Performance's meteor scene.

## Checked headless

On main f5649140 plus the patch:
- import with 0 script errors;
- render gates 25 of 25 with 0 shader errors;
- web export clean.

## Measured

In the EP's quiet slot, 2026-12-02 03:50 to 04:05, on main f5649140 with and without the patch. Record: `runs/f5649140/warm-clash-meteor-timing.txt`.

**The acceptance** (the EP, 2026-12-02, for both halves): the first use's frame, alone or together with the frame before it, costs no more than one median frame plus 4 ms, or two median frames plus 4 ms. Either holding is a pass.
- With vsync off, a long frame often follows a short one, so a one-frame limit fails ordinary frames too: the meteor scene's 95th percentile is 33 to 40 ms.
- And a scene's own heavy stretch can make the frame before a first use long: in the clash scene it is 29 to 32 ms in every build.

The first wording was "no more than the median frame plus 4 ms", then the pair alone.
- Production's `next-jobs-2026-12-01.md` (Rendering 1) has this wording.
- Production's tracker (`status.json`, `milestone-rows.md`) still quotes the pair alone.
- Performance's `perf/tools/frame-bench.mjs` (`--mark`), `perf/tools/meteor/README.md` and `perf/meteor-first-2026-12-02.md` quote the first wording.

**Result:** the meteor passes paired. The clash passes alone with `inset-first-sweep` (below).

**The first clash** (`frame-bench --scene clash --reduced`, on exports with Performance's `hook-perf`; valid by the load rule):

| | main | + this patch |
| :--- | :--- | :--- |
| Frame median | 19.1 ms | 19.1 ms |
| The first clash's frame | 1,562.7 ms | 74.7 ms |

The patch removes 95% of the hitch, but the clash still doesn't pass. Even if the frame before it cost nothing, 74.7 ms is at least 32 ms over two medians plus 4 ms (42.2).

What's left is the clash tick's own work: its view time is 56.8 ms, the same as main's 56.4. It is Camera's strip showing for the first time and sweeping 2,416 buildings before its tile ground exists (`runs/f5649140/clash-tick-view.txt`). That is not a shader compile, so a longer warm-up list won't remove it. Its fix is `pending/inset-first-sweep/`.

**The first meteor** (Performance, `perf/meteor-first-2026-12-02.md`, their staged route on 1cdfe064): main's first trail frame is 129 ms. With this patch it is 36.9 and 31.4 ms. With the frame before it, that is +3.4 and +1.2 ms over two medians, so the meteor passes. My own reads on the real page stopped at the mode menu (`go=1` predates the menus) and were not used.
