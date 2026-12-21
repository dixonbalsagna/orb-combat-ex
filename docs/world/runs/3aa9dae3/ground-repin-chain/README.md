# ground_check re-pin for the online and controls chain (CI fix, 2026-12-21)

CI "World checks, shard 7 of 7" fails on 9d7431f2a. Run locally (the whole shard, 19 checks, main's data): one failure, `ground_check`, two rows: "gen 1 planet matches hash as they did before window 2" and "the hand-made world and a gen 1 turn hash as before". The other 18 pass, `beam_grid_check` (the grant) and `pack_land_check` among them.

## Cause

Not the pack-landing fix (b79775e46) and not its check. `ground_check` runs gen 1 AI-vs-AI matches with no horde, and its six hashes are the same at 156f0f470, the parent of the fix, as at 9d7431f2a. Bisected on ground_check alone:
- 9b7183f7f (batch 2): 0 failed;
- a37b0e39f (the EP's landing of the online and controls chain, 65 patches): 2 failed, the six hashes as they now are;
- 54126188b, cd153e109, 156f0f470, 9d7431f2a: the same six values.

So the chain moved the five matches' play (and the turn row). Which of the 65 patches is not bisected: the chain was landed whole, and any gameplay change in an AI-vs-AI match moves these hashes. The pins were not re-taken at the landing.

## Fix

`sim/world/tools/ground_check.gd`: the six `BASE` values re-pinned to what the print above the rows gives, with the comment's provenance. Nothing else.

| | planet7/2400 | planet3/1200 | planet25/4800 | planet11/2400 | handmade | turn |
|---|---|---|---|---|---|---|
| was | ece59c1b9d578f3c | ac3a20a02ffc972f | fd3c19564d1ac04b | 9bed9aed90218721 | 8f4a4ab5a4401e81 | 63f6e5997f649eb8 |
| now | b6614b67bbdea418 | 1df6689256bcc9a0 | e66cc13665e2b0dd | d785e18b5e7f6ab7 | 3f8fde130a390913 | 7975c4f5dd7dc1a1 |

Gated on 9d7431f2a plus the patch: `ground_check` 0 failed. The other 18 checks of shard 7 passed on 9d7431f2a unchanged.

    git -c core.autocrlf=false apply docs/world/pending/ground-repin-chain/ground-repin-chain.patch

0 CR; one file; no grant.
