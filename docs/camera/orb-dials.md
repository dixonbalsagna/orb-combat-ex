# Orb's camera dials (Camera, 2026-12-14)

Two settings on the split rig for Orb to try by hand on the dev keys (the stand-in's "fast but readable" note, `docs/ep/proposals/fast-but-readable-2026-12-14.md`). Tools' dials set them; the camera does the rest. Both act only on **the calm picture of one player in a Pile-On**. Two players, duels and the halves of a split are untouched. **At 0 both give today's picture, to the last digit.**

## `SplitRig.lunge_gentle` (0, 1 or 2)

How the picture follows the player's own lunges.

- **0:** today.
- **1, the recommended one** (`docs/camera/runs/193f6d161/lunge`):
  - the player's box is roomier: 0.30 to 0.70 across and 0.47 to 0.85 down, against today's 0.38 to 0.62 and 0.55 to 0.82;
  - on a lunge, the picture starts at once toward the place it will land;
  - it takes up speed at most 16 screen widths a second, each second (`CamParams.LUNGE_EASE`).
- **2, the gentler one:** the same, with 10 (`LUNGE_EASE_GENTLE`). It falls behind more often and snaps the player back from the edge.

The player is never let out of the picture: the hard keep at the edge is the same in all three.

## `SplitRig.pile_top_speed` (screen widths a second; 0 = no ceiling)

While a fight is on (an enemy within reach), the picture moves no faster than this. Travelling between fights is not limited.

- It is brought down to the ceiling gently, at most 0.1 of a width a second per tick (`CamParams.TOP_EASE`), so the ceiling makes no jolt of its own.
- Near the edge of the picture it gives way, so the player is never let out.

The steps offered: **1.5 and 1.0.** Today's picture, in a fight, goes up to 2.1 widths a second at 99 in 100 and 4.7 at the most (Orb's build state, 12 matches).

**It is a weak lever.** Most of the picture's fast moves come with the player's own lunges near the edge, where it must give way. On its own, 1.0 halves the time over 1 width a second (6.4% of a fight to 3.7%). With the new lunge camera on, it changes nothing measurable, because that camera already keeps those moves gentle.

## Checks

`pile_calm_check --dials` plays every setting on the same 12 matches beside today. The whole check runs with both at 0.
