# "pack reel" and "flurry half" join anim_check's push set (Orb's-state CI)

Tools, 2026-12-15. EP's ask: the two sections were red on main in Orb's state and CI never saw them (Animation's fix landed, d3a8c85e1).

## What it does

`_test_pack_reel` and `_test_flurry_half` go into `SETS["push"]` in `render/anim/tools/anim_check.gd`, so the `orb-state-anim` job (`anim_check.gd -- --set=push`) runs them on every push. The set goes from 62 to 64 sections of 122. Nightly runs are unchanged (they run every section already).

| Patch | sha1 (12) | Files | Owner |
| :-- | :-- | :-- | :-- |
| `grant-animation.patch` | `43fd7b79d9e3` | `render/anim/tools/anim_check.gd` (two names in `SETS["push"]`) | **Animation** grant (there is no flag to run one section, so the list is the place) |
| `tools.patch` | `44198c3c316b` | `.github/workflows/ci.yml` (step name and time note), `tools/ci-budgets.json` (the job's note) | Tools |

Cut on `d3a8c85e1`. Both in one commit; apply with `git -c core.autocrlf=false apply`.

## Time

By `anim_check`'s own table the two are 30.6 and 51.4 s (82 s); in my run 34.8 and 58.7 s. The job was about 14 of its 20 minutes; **about 17** with them (limit 30).

## Checks (scratch clone at `d3a8c85e1`)

- `--parts-selftest` 0 failed.
- **The whole push set in Orb's full state** (28 keys of 25 rows, read back): **64 sections, 11,273 checks, 527 s, 0 failed**, 0 SCRIPT ERROR; `pack reel` 19 checks and `flurry half` 8 checks among them, so they pass inside the set and not only alone.
- `check-workflows`, `check-workflow-shell` (536 scripts), `ci-budgets-check` ok; 0 CRLF.

## Risks

- My 527 s is slower than Animation's 363 + 82 (my PC had other work): the first CI run gives the real minutes, and I will write them in.
