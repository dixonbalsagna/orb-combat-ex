# grunt-shrug (Animation, 2026-12-11): a winding grunt soaks up a light (GB-020)

Two patches, **on top of `../pack-reel/`**. Apply both together:

1. `grunt-shrug.patch` (Animation's paths).
2. `grunt-shrug-tools-grant.patch` (**Tools' grant**: an optional `shrug` block in `tools/schemas/anim-horde.schema.json`).

The account is `docs/animation/grunt-shrug.md` (in the patch).

## The hook (agreed through the EP; Encounter builds it, nothing shows until then)

The cue `horde_shrug` (actor the grunt; text `light` or `shot`; source `bruiser` or `speedster`), on the same tick as the blow's damage event. The grunt stays in phase 3 with its due tick kept. Never for fodder, for a medium, a heavy or a charged shot, or for a blow that fells. The animator reads only the actor and the tick. **Lands with Encounter's GB-020.**

## What it shows

The grunt gives under the blow (chest curled in, chin tucked, knees bent, hips pressed toward it) with the cocked arm still up, springs back and swings. 14 ticks. No flinch for that blow, no glow or marker.

## Gate

The same run as `../pack-reel/README.md` (main plus both). The 13 "grunt shrug" rows pass; they hand the animator the blow and the cue as the sim would. (The two shot rows were added after the full run and run on their own.)

## Look pair

Captured with a **scratch** stand-in for Encounter's rule (not in any patch), bruisers and a speedster, the wind-up held to 36 ticks so the light can reach it. Before = main's animator with the same rule (the old flinch over the wind-up). Flash read passes in both modes (2.5, the same before and after). Stills are out of the repo.

## Risks and needs

- Not yet seen with Encounter's real rule: look once more when it lands.
- Rendering's white hit tint still plays on the shrugging grunt (the blow does land). If it should not, that is Rendering's change on the same cue.
- No sound of its own (Audio's, on the same cue, if wanted).
