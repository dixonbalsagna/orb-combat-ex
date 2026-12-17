# Look gate: Camera's lead-room (docs/camera/pending/lead-room/, sha1 1e83c9a4) on HEAD a9b9c8b84

Rendering, 2026-12-16. **Verdict: the look is better and nothing looks worse, but in Orb's state lead-room tips the one two-player flash clip expected to pass over the gate (3 against HEAD's 2.5). By the gate's rule it can't land as it is.**

## The scene

- **Setup:** `render/camera/tests/pile_calm_check.gd`'s together scene, played on the web build:
  - a two-player Pile-On, seed 1004, the check's own pads (its `Pad` and `_intent`, driven through a scratch page word);
  - main's data with the calm picture on (`pileOnCalm` true; the check forces it on, and on main's data it is otherwise off in the game);
  - reduced flashing, 1280 × 720.
- **Frames:** ticks 380 to 440 and 2,270 to 2,330, which cover Camera's two windows (400 to 420 and 2,290 to 2,310).
- **Builds:** the same tree exported twice, HEAD and HEAD + lead-room.

## Stills and GIFs

In `docs/rendering/img/lead-room/`, git-ignored because they show fighters. HEAD is on the left (`a9b9c8b`, blue bar), lead-room on the right (`1e83c9a`, orange bar).

| Tick | HEAD: the pair across the 1,280 px | lead-room |
| --: | :-- | :-- |
| 410 (`lead-room-a-t00030.png`) | about 60 to 160 px: at the left edge | about 380 to 480 px |
| 420 (`lead-room-a-t00040.png`) | about 410 px | about 530 px |
| 2,300 (`lead-room-b-t00030.png`) | about 1,090 to 1,180 px: near the right edge | about 810 to 890 px |

- The halves differ in every frame of both windows (up to 356,000 px).
- With lead-room the pair stays nearer the middle, and the picture catches up with the dash a moment sooner.
- In the GIFs (`lead-room-a.gif`, `lead-room-b.gif`) the catch-up is an eased move: no jerk, no cut, nothing over the fighters.
- Nothing looks worse.

## Flash

**The README's line "the flash clips can't move it" is not right.**
- The flash set has seven two-player Pile-On clips (`pileon-*-2p`, `pileon-apart`, `pileon-scatter`).
- In Orb's state the calm picture is on, so lead-room acts in them.

**The one of them expected to pass, `pileon-scatter-night-2p`,** read in Orb's state on HEAD and on lead-room, the same tree exported twice:

| | 960×540, full scale | 960×540, half scale | 1024×768 |
| :-- | :-- | :-- | :-- |
| HEAD | PASS, 2.5 (area 2.5) | 2 | (the capture hung; not read) |
| lead-room | **OVER GATE, 3** (area 3); read again: **3** | 2 | PASS, 2 (half scale: area 3) |

- **What differs in the events:** they are the same in both builds except one. Lead-room adds a dark change at tick 82, at 2.7 times the threshold.
- **When:** ticks 78 to 84, at the start, as the two players drift apart. Lead-room's sharper catch-up pans the picture quickly left, and the dark town at the bottom sweeps across the frame (`docs/rendering/img/lead-room/scatter-lead-78-80-82-84.png`).
- **The rule:** HEAD already sits at the gate (2.5). sources.json records 1.5 at both sizes for this clip, so main has crept up since; not mine to chase. Lead-room adds one flash on top.
- **For Camera:** this is the "comes back as sharply as near an edge" part (`POC_GIVE`), or the take-up 3 times as sharp, acting while the pair separates. The README's own table shows the sharper return alone halves the side-third time (2.5%). Holding lead-room off once the pair is moving apart, or easing the return when they are far apart, may keep the gain without the sweep. Captures ran at 7 to 10 frames a second, valid under RL-131.
