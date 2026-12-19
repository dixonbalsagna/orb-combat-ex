# lanes-seam (World, 2026-12-18): a town over the seam painted the whole planet with street

Rendering's finding, through the EP. Made on 0e5f4ed25; applies on 8475b721f.

    git -c core.autocrlf=false apply docs/world/pending/lanes-seam/lanes-seam.patch

## The fault

`sim/world/plan.gd` took a district's stretch as the least and greatest of its buildings' wrapped x. A town straddling x = 0 has buildings near 0 and near W, so its stretch ran nearly the whole way round, and the ground shader paints a street wherever a pixel falls in a stretch. Scanned: small seeds 1 to 40 (seeds 15, 22, 27, 36, 40 have one) and medium 1 to 30 (8, 10, 16); about 1 in 10. A cross street of a district beside the seam could also be written past W or below 0 (seed medium 2), which the shader misses.

## The convention (for Rendering)

**b > W.** A stretch is `[a, b]` with `a` in [0, W) and `a < b`; over the seam `b` runs past W. A reader asks `fposmod(x - a, W) <= b - a`. A cross street `[x0, x1]` is written on its district's side, so over the seam it can be past W too: ask `fposmod(x - x0, W) <= x1 - x0`.

Not `a > b`: that already means "no stretch" (a place off the ring, `planet_world.gd` writes `a 1, b 0`).

**Rendering needs the change too**: `street_weight` and `block_paint` test `x >= a && x < b`. With this patch alone a seam town is painted from `a` to W only, and not from 0 to `b - W`; today it paints nearly everything. The smooth ends want the same: `d = mod(x - a, W)`, then the two smoothsteps on `d` against `0` and `b - a`.

## What moves

**No golden, hash or replay.** The stretches go only into the lane table (`S.lanes`), which is derived and not hashed. Buildings, their order and their districts are untouched.

- Tick-0 gameplay state hash, 16 planets (small and medium), before and after: identical on all 16. The lane table differs only on the seeds with a town on or by the seam; on the other seeds it is bit for bit.
- `parity.gd` on the patched tree: the golden check passed, 90 of 90 rows.

The sim does read `S.lanes` in two places no default game reaches: the depth rules (depth is off) and a setup's `"start": "crossing"` demo start. Both wrap their differences, so a `b` past W reads correctly.

## Checked

- `sim/world/tools/lanes_seam_check.gd` (new, in `tools/world-checks.json`): 0 failed ([results.txt](results.txt)) on small 15, 27, 40 and medium 2, 8: every stretch starts in [0, W) and is under a quarter of the planet; every peopled building stands in its district's stretch; every cross street is short and on its district's side; 9 districts run past W.
- `--negative-control` (the stretches as before): 5 rows fail.
- On a shallow copy of 8475b721f with the patch: `validate.js` and its self-test, the determinism, horde-default, city-AI and scripts-table checks, `world-checks --verify`, both ratchets and record-paths pass.
- `git apply --check` on the repo: clean; 0 CRLF.

Seen on the way, not changed: some cross streets stand 1,600 to 2,000 units past their district's stretch (small 15 and 27, medium 2 and 8), where the plan's buildings were not laid. That is as before and away from the seam. The shader paints only where some district's stretch covers the pixel (`street_weight`), so such a street shows only if another stretch reaches it.
