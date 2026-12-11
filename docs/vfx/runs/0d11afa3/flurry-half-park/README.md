# flurry-half: a light that counted half is drawn lighter

VFX, 2026-12-11. Render only. Built on 0d11afa38. Apply: `git apply docs/vfx/pending/flurry-half/apply.patch`. Needs nothing from Encounter's park to land, and shows its effect only once the flurry rule's cue exists (`horde_blow` "half", Encounter's `docs/director/pending/gb020-flurry/`). With the rule off, or before it lands, no cue comes and no picture changes.

## What the player sees

A light that counted half on a bruiser or a speedster throws a smaller spark than a whole light's: 4 streaks of the whole light's 9, at 0.7 of their speed. A bolt that counted half hits at 0.6 of the whole hit's size (flash, ring and burst). Nothing on the fighters: no glow, outline, marker or number. A whole light is unchanged to the pixel.

## How

- The sim sends the cue right after the hit's own events (spark, shake, damage). `VfxHorde.lighten` gives the reference consumer a copy of that blow's spark with fewer bits and less speed: the nearest damage event of the cue's seat before it, and the sparks within 120 by 200 units of it. The sim's events are never touched (Audio and the hash read the originals).
- A bolt's half is found the same way (`half_shots`, by shot id) and `shots.gd` draws its hit at `bolt_k`.
- The numbers are `data/vfx/horde.json` group `half` (`spark_share` 0.45, `spark_min` 3, `speed_k` 0.7, `bolt_k` 0.6), with its schema (`vfx-horde.schema.json`) and the shipped defaults. `docs/vfx/horde-fx.md` has the row.

## What to know

- After a half, the same spark stream gives later sparks a different scatter, because fewer bits were drawn from it. Their count and look are the same. It only shows in a before-and-after diff, and the stream is the view's own (no sim state, no hash).
- Tools may want a bent case for the new `half` group in `tools/fixtures/cases.json`; the existing horde cases still pass (they mutate the live file).

## Checks

See docs/vfx/runs/0d11afa3/flurry-half.txt. In short:

- `effects_check`: 1386 ok, 0 fail, 0 script errors (11 new rows, one of them on the real sim with Encounter's flurry patches applied: sparks of 9, 4 and 9 bits for a whole, a half and a whole light).
- Control: with the lightening off, 4 of the rows fail.
- Staged pair, both flash modes: PASS before and after (general 1.5, red 0, area 2.5 or less, memory 1.5, no dips).
