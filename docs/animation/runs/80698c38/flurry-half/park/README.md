# flurry-half (Animation, 2026-12-11): a flurry's half barely moves the grunt (GB-020's speed half)

Two patches, on main 0d11afa38. Apply both together:

1. `flurry-half.patch` (Animation's paths).
2. `flurry-half-tools-grant.patch` (**Tools' grant**: an optional `half` block in the reel window of `tools/schemas/anim-horde.schema.json`).

The account is `docs/animation/flurry-half.md` (in the patch). It works from Encounter's cue `horde_blow` with text `half`; **without the cue nothing changes**, so it can land before or after Encounter's `gb020-flurry/`. Audio's entry for the new text lands with Encounter's, as their README says.

## What it shows

A half is a small nudge in place of the reel (0.3 of the throw-back for 5 ticks), not counted in the two reels' turns, none while a whole reel is still up, and the generic hit reaction at half size. A half on a winding grunt still shrugs, exactly as a whole light does (the checks compare them). No glow, outline or marker.

## Gate (on main 0d11afa38 plus this patch)

| Gate | Result |
|---|---|
| `anim_check` | 12,067 checks, pass |
| `horde_draw_check` | 0 failed (69,930 checks) |
| joint, held and lead scans, strict; determinism | pass |
| golden | identical to main |
| data validate, content screen | 0 errors, 0 hits |

The 8 "flurry half" rows pass; with the half handling removed, 4 fail.

## Look pair

Pile-On, one player, the game's own camera, seed 4: a masher's light every 10 ticks on a bruiser, **with Encounter's three patches applied in both builds** (so the sim's halves are real). Before = their rule with today's reels, after = this patch. Stills are out of the repo. Flash read passes in both modes, before and after (2 to 2.5).

## Risks

- First values for Orb's eye: the nudge's weight 0.3 and 5 ticks.
- The cue is read on the tick it is sent. A catch-up frame that ran a whole light and a half in one go shows the later one's picture for both; rare, and only the reel's size.
