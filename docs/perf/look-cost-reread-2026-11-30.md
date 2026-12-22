# L13 re-read: VFX's cheaper aura (2026-11-30)

Performance and Platform. Reads `docs/vfx/pending/look-cost/` (both patches) against the old aura on the same commit, 7a24ccaa. Both builds carry `docs/rendering/pending/look-warm/look-warm.diff`.

## How it was read

- As L13 (`look-cost-2026-11-29.md`): web build, headless Chrome at 1280x720, Orb's PC, the same clash scene, one fighter wearing the look.
- Old and new aura ran side by side in each round, so the difference between them is VFX's change alone. Two rounds on the built-in graphics, the order swapped.
- Every run used here passed the quiet rule (load 60% or less, under 4 Godot jobs). That rule does not see another session's capture browser, which shares the graphics chip.
- **Untrusted: the runs from about 09:40 to 09:49** (17:40 to 17:49 UTC), when a Tools capture ran beside mine. They are all on the card: golden and Orb's find at High (old and new), the second look-off run there, and the one Medium run. No built-in, load-time or first-use figure falls in those minutes.
- Not read: the card at Medium and Low (stopped when browser runs were stood down; L13 found nothing measurable there), the desktop build, the second PC.

## Added by one aura, built-in graphics, mean ms (average of two rounds)

| Look | High old | High new | Medium old | Medium new | Low old | Low new |
| :-- | --: | --: | --: | --: | --: | --: |
| blue_jump_sparks | 0.93 | **0.62** | 0.45 | 0.51 | 0.36 | **0.19** |
| black_plasma_waves | 0.79 | **0.49** | 0.42 | 0.38 | 0.37 | **0.27** |
| golden_cloud_atom_rain | 0.22 | 0.16 | 0.22 | 0.18 | 0.14 | 0.11 |
| orb_first_find | 0.16 | 0.17 | 0.18 | 0.19 | 0.13 | 0.12 |

- **High:** the two heavy looks save about 0.3 ms, in both rounds. High now costs about 0.1 ms more than Medium for them, against 0.4 to 0.5 before.
- **Medium:** no change I can measure.
- **Low:** the two heavy looks save 0.1 to 0.2 ms. Golden and Orb's find are too cheap to show a saving above 0.05.
- The old aura here reads within 0.15 ms of L13's numbers.
- **Card, High:** nothing measurable for blue and black, old or new (they read 1.70 to 1.75 ms against 1.71 and 1.84 with the look off). Golden and Orb's find on the card are untrusted.
- **95th percentile:** noise decides it (-1.5 to +1.7 added, old and new alike). No steady change.

## Unchanged

- Draw calls: 227 with one aura against 226 with none, old and new.
- Script: 0.05 to 0.07 ms a frame.
- Switch off: the new build matches the old one (13.24 to 13.29 against 13.25 to 13.33 ms; same draws; no look program).
- **Long frames at High remain:** blue and black still read about 30 ms at the 99th percentile in all four new readings. The same figure turns up now and then in other runs (once with the look off), so it marks frames near the edge of two screen refreshes rather than a spike of its own.

## First use and the boot link

| | Old | New |
| :-- | --: | --: |
| Look shader build at load, built-in (3 runs) | 1.16 to 1.17 s | **1.40 to 1.42 s** |
| Look shader build at load, card (3 runs) | 1.11 to 1.12 s | **1.36 to 1.39 s** |
| Worst frame in 2 s after first draw, built-in | 27 to 32 ms | 27 to 30 ms |
| Worst frame in 2 s after first draw, card | 25 ms | 21 to 25 ms |

- **The new shader takes about 0.25 s longer to build**, on both chips and in all six runs. It is asked for about 24 s into the start (22 s on the card), behind the loading screen.
- No frame over 33 ms after first draw, old or new.
- **look-warm does its job:** under the capture hook the look's program links before ready and none after. The first-draw frame there is now about 0.5 s (L13: 2.0 to 2.2 s), and a 0.46 to 0.51 s frame falls on the same tick with the look off, so what is left is not the look's.

## Against the budget (1.0 ms added at the middle)

- One aura: inside at every level (0.6 ms at most).
- **Two heavy auras, by arithmetic only:** about 1.0 to 1.2 ms at High (was 1.6 to 1.9), 0.8 to 1.0 at Medium, 0.4 to 0.5 at Low. High is at or just over the budget, before beams and blasts have a look.

## Files

- `runs/7a24ccaa/look-reread/`: `timings.txt`, `matrix.log.txt`, `build-new.txt`, `build-old.txt`.
- `tools/look-reread/`: `prepare.mjs`, `matrix.mjs`, `boot-compile.mjs`, `tabulate.mjs`. Uses `tools/look-cost/` to build and measure.
