# pack-reel (Animation, 2026-12-11): every light on a Pile-On enemy shows, and the third knocks it off its feet

Two patches, on main 5d78adba0. Apply both together (the data needs the schema grant):

1. `pack-reel.patch` (Animation's paths).
2. `pack-reel-tools-grant.patch` (**Tools' grant**: `tools/schemas/anim-horde.schema.json`, two optional keys in the window block, `again` and `calm`, and the fallen block's description).

The account is `docs/animation/pack-reel.md` (in the patch).

## What was wrong (measured on main)

- A light landing on an enemy that was already reeling drew nothing, so a string showed only its first reel.
- That first reel moved the head 6.7 units of a 68-unit body, about a pixel or two at Pile-On's framing.
- The fell was 3 ticks of stagger, then flat: the enemy was simply lying down.

## What it does

Thrown back, then doubled over, then knocked off its feet and onto its back (20 ticks). A struck enemy turns to its seat on the blow. Render only.

## Gate (main plus pack-reel and grunt-shrug)

| Gate | Result |
|---|---|
| `anim_check` | 12,002 checks, pass |
| `horde_draw_check` | 0 failed (pack-reel alone: 70,019 checks) |
| joint, held and lead scans, strict | pass |
| determinism | pass |
| golden | identical to main |
| data validate, content screen | 0 errors, 0 hits |

## Look pair

Pile-On, one player, the game's own camera, lights 14 ticks apart, seed 4. Stills are out of the repo (paths in the report).

**Flash read:** the clip counts 3 general flashes in both modes **before and after alike** (over our gate of 2.5, not over 3). The poses add none; it is main's own picture of fast lights in Pile-On (the white hit tint). For the EP to route.

## Risks

- A body sent 1 bh by a medium leaves after 6 ticks, and the fallen picture then draws it at rest: the fall is cut to flat from its 6th tick.
- First values for Orb's eye: the two reel poses, the fall's 20 ticks, the reel at 0.85 under Reduce motion.
