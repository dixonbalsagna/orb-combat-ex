# beam-width's cost: how to run it

Performance and Platform, the EP's brief of 2026-11-30. What do VFX's wider beams (`docs/vfx/pending/beam-width/`, trial only) cost in milliseconds? **Timed 2026-12-01 on 6094eb05:** `../../beam-width-2026-12-01.md` (the 32 asked runs, `--only a-`).

## What is compared

- Main against main + the park, both from eab96c82, web builds, with the `beam_trial` switch on in both (Tools' own switch list).
- One frozen frame, drawn 360 times with vsync off, at 1280x720.
- **Flight:** stage 6, tier 4, the pair 3,000 apart, the rival lifted off the line once the beam has left.
- **Struggle:** stage 6 against a stage-1 answer, 6,000 apart, read after the answer has swelled to full width. Closer than that the first beam lands before the answer gets out.
- Reduce flashing on (what players have).

The scenes are staging: they hold the fighters in place and set their power. Both arms freeze on the same tick with the same sim state (`../../runs/eab96c82/beam-width/scene-check.txt`). The drawn half-width there is 176 units with the park and 51 to 58 without.

## Commands

`<S>` is a new scratch folder with no spaces in its path.

```
node docs/perf/tools/beam-width/prepare.mjs --out <S> --rev eab96c82 --template <web template zip>
node docs/perf/tools/look-cost/build.mjs --out <S> --rev eab96c82 --prev eab96c82
node docs/perf/tools/beam-width/matrix.mjs --park <S>/head/build/site --main <S>/prev/build/site --out <S>/runs
node docs/perf/tools/beam-width/tabulate.mjs <S>/runs
```

- `head` is the park, `prev` is main (the names are `build.mjs`'s).
- To check the scenes headless first: copy `scene_check.gd` into `<S>/head/probe/` and run `bash tools/godot-run.sh --path <S>/head --script res://probe/scene_check.gd` with `ORB_RUN_DATA` set; the same for `prev`. Delete `probe/` before any export.
- `matrix.mjs --list` prints the 56 runs, the asked ones first: the built-in graphics at three levels and the card at High, two rounds. Then the beams hidden, the beam as a stream, 1920x1080, normal flashing and tier 2.
- About an hour of quiet PC. A run counts only with no other capture browser, load at 60% or less and under 4 Godot jobs, before and after.
- Saved frames (`<S>/runs/frames/`) show the fighters: they stay in scratch.

## The 33 ms frame follow-up

`node docs/perf/tools/beam-width/tail.mjs --park <S>/head/build/site --main <S>/prev/build/site --out <S>/tail` takes six runs that keep every frame time (`measure.mjs --raw`), waiting for a quiet machine itself; `--read <S>/tail` prints the table again.

## Budget to read it against

- The Look Profile spec, section 6: with both auras, two beams in a clash and four blasts, at most 1.0 ms added at the middle and 1.5 ms at the slow end.
- `../../budgets.md`: the whole frame, 8.3 ms at the 95th percentile on this PC.

If main has moved past eab96c82 under `render/` or `data/vfx/`, check that the park still applies and pass the new commit to `prepare.mjs` and `build.mjs`.
