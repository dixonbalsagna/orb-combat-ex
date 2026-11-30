# The brawl pass: chunkier hits, more variety (Audio and Music, 2026-11-28)

Orb (2026-10-16): chunkier, not tinny; and "a lot of improvements to our sounds" in alpha. **Nobody has heard it.** Off by default: `audio/data/chunk_cues.json` `enabled`. Orb judges from the clips (`listening-sheet-brawl.md`).

## What changes when it is on

- **Light, lite, medium, grind, heavy, guard, double** are new recipes; ids, levels in `brawl_cues.json` and pitch rules are unchanged.
- **Variety:** light, medium, heavy and guard each have **three different takes** (not one recipe jittered) and more variants: light 9 (was 4), medium 6, heavy 6, guard 6.
- **Weight:** a sub-bass body under every blow, longer low tails on heavy and double, and low-pass noise in place of band-pass, whose upper side was adding brightness.
- **Steps:** light rings 0.08 s, medium 0.18 s, heavy 0.55 s.
- **Launch:** its own sound (`impact.launch`: a heavy smack, then the air tearing after the body) instead of the rush's whoosh pitched down.

## Measured (a small speaker's view, as `tone_check` hears it: centroid, share over 2 kHz)

| Hit | Now | New |
| :--- | :--- | :--- |
| Light | 472 Hz, 3.8% | 450 Hz, 1.1% |
| Light, lite | 417, 3.3% | 347, 0.6% |
| Medium | 566, 4.5% | 437, 1.3% |
| Medium, grind | 565, 3.9% | 381, 0.6% |
| Heavy | 754, 7.5% | 434, 0.8% |
| Guard | 663, 6.7% | 371, 0.5% |
| Double | 705, 5.6% | 518, 1.4% |

Darker everywhere. **The risk is the other way now:** it may read as muffled on a laptop. The sheet asks.

## Checked

`audio/tools/chunk_check.gd` (off is the old recipes exactly; on: every variant clean and different, the steps, no brighter than before, the launch). With the pass on, the other audio checks pass too, the perfect follow-up's timing check among them; `moments_check` now pins itself to the old hits. Rendering all the new variants takes about 0.7 s on this PC (spread by the warm-up).

The clips are made by `chunk_check.gd -- --render` (they land in `audio/preview/chunk/`; the copies for Orb are in `docs/audio/clips/brawl/`).
