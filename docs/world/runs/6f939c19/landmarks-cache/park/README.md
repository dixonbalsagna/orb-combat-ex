# landmarks-cache (World, 2026-12-18): `inView` keeps each place's skyline

Performance's finding ([half-second-spike-2026-12-18.md](../../../perf/half-second-spike-2026-12-18.md)), through the EP, with Encounter's idea: a landmark's `top` and `count` don't depend on the eye. Made on 46e189283; applies on 1d6271642.

    git -c core.autocrlf=false apply docs/world/pending/landmarks-cache/landmarks-cache.patch

## The change (`sim/world/landmarks.gd`)

`inView` keeps each building's roof in three parts (its ground at its planet point, the strip's mark over its footprint, its standing height) and each place's `top` and `count`. A call brings only what changed up to date:

- **a building hurt, felled or a floor gone:** that building and its place;
- **a new crater:** the buildings in the store's boxes it lists;
- **a mark on the strip, or a turn with marks on it:** the marks of the buildings over a marked column;
- **a superseding record, a rollback that shortens or rewrites the store, new generation records:** everything.

Every input is compared as it is (arrays, not hashes; the store by its length and its running hash, as its own index does), so a kept answer is what a fresh walk would give. With depth on, or buildings not bound to the state, it walks as before. No API, data, state or hash change.

## Measured (Performance's hook, `prepare.mjs --orb-state --frame --spike`, two players, brawl scene, 3 minutes, one run each, below-normal priority, load 10 to 17%)

| | Before | After |
| :--- | :--- | :--- |
| Frames over 33.4 ms (of them on the half second) | 438 (319) | 55 (6) |
| Median frame on half-second ticks | 39.1 ms | 16.0 ms |
| `_showSample`, median / worst | 24.9 / 34.1 ms | 1.8 / 7.2 ms |
| `reach` calls of 1 ms or more, median / worst | 862, 12.3 / 18.4 ms | 139, 3.2 / 5.8 ms |

`warm` (the first live tick) takes 1.2 to 1.5 s before and after: it reads every building once, as it did.

## Checked

- `sim/world/tools/landmarks_cache_check.gd` (new, in `tools/world-checks.json`; two seeds in CI, `--seeds=8` for all): **0 failed on the 8 view seeds, 1,920 answers compared with a fresh walk, all equal** ([results.txt](results.txt)): at the start, through 20 seconds of fight, buildings hurt, felled and cut a floor, craters and a superseding one, turns, strip marks raised, dug and cleared, and a rollback.
- `--negative-control` (never brought up to date): 10 rows fail.
- `parity.gd` on the patched tree: the golden check passed, 90 of 90 rows.
- On a shallow copy with the patch: `validate.js` and its self-test, the determinism, horde-default, city-AI and scripts-table checks, `world-checks --verify`, both ratchets and record-paths pass.
- `git apply --check`: clean; 0 CRLF.
