# two-middle-line: the two-player middle row re-based for the calmer pack (test only; Rendering's lines)

Applies on top of `rows-calmer-pack`. File: `render/camera/tests/pile_calm_check.gd`. No camera code, no data.

## What changed in the picture

With two players together on one screen in Pile-On, the calm picture keeps their pace to at most 1 width a second
(`POC_TWO_PACE`). When the pair flies fast together, they run a little ahead into a side third of the picture for a moment.
Nobody leaves the picture (0 ticks off in every read below). The calmer pack has the two fly together more, so on main's
data (far-flat-out off) it happens more often:

16 two-player "together" matches (seeds 1000 to 1015, 50 s each), the pair's middle in an outer third of the picture:

| Data | Calm picture | Ordinary camera | Worst match | Enemy under the interface | Pack blows |
| :-- | --: | --: | --: | --: | --: |
| Main's data, old pack | 3.2% | 1.0% | 7.1% | 1.2% | 303 |
| Main's data, calmer pack, refill 30 | 9.8% | 1.1% | 15.3% | 1.6% | 14 |
| Main's data, calmer pack, refill 12 | **5.0%** | 1.5% | 10.5% (seed 1004) | 1.4% | 80 |
| Orb's state, refill 30 | 1.7% | 1.8% | 3.0% | 1.1% | 54 |
| Orb's state, refill 12 | **0.8%** | 1.0% | 1.4% | 1.0% | 240 |

Each moment is short, mostly 0.2 to 0.5 s. On the row's own two seeds (1000, 1004) with refill 12, main's data reads 6.9%
(ordinary 1.4%), at the nearest 70 px of 1280 from the edge. Orb's state reads 0.8% (ordinary 0.9%), at the nearest 249 px.
The interface part reads 2.1% on main's data and 1.6% in Orb's state, against the ordinary camera's 0.4% and 0.5%.

**Plainly: on main's data (far-flat-out off) the pair sits off-centre 6.9% of the time on this row's seeds, against 1.4%
for the ordinary camera. In Orb's state it is centred (0.8% against 0.9%).**

## The lines (Rendering's, docs/rendering/runs/fac7f3815/calm-two)

- `TWO_EDGE` 0.05 to **0.08**: the most of the time their middle may be in an outer third.
- New `TWO_NEAR` **60 px**: their middle never nearer the picture's edge than this (70 on main's data, 249 in Orb's state).
  It is a new floor the old row did not have.
- Interface: no more than the ordinary camera + 1%, or `TWO_FOE` **2.5%** if that is more (the ordinary camera reads 0.1 to 0.5%,
  the calm picture 1.0 to 2.1%; the worst single match 3.8%).

## Owed

The lead-room fix in the camera: the picture's pace limit lifts while the pair's middle is outside its box, so they keep
room ahead. Then `TWO_EDGE` goes back to 0.05 and `TWO_FOE` comes out. After Orb has played, with the look gate.

Needs Rendering's yes on the three lines before it lands. Proofs: results.txt.

**Rendering, on landing (2026-12-15):** the interface line is needed in Orb's state too: there an enemy sits under the interface 1.6% of the time against the ordinary camera's 0.5%. "Centred in Orb's state" is true of the pair's middle only. No blow came from an enemy never in a picture. When the lead-room fix lands, TWO_EDGE goes back to 0.05 and TWO_FOE comes out.
