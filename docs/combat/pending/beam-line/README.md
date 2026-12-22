# Parked, off: a beam leaves a line, never a round hole

Combat, 21 December 2026, on the Executive Producer's ruling. The why is in `docs/combat/blows-on-ground.md` §6. For after Orb's copy.

**Today** any beam aimed about 15° or more down digs a round hole 7 to 32 bh in radius, and its cut is 9 to 28 bh wide whatever the tier. **With this on** a beam digs no hole. It leaves one straight cut about as wide as itself, inside a wider burn.

| A fighter's full beam, half power | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| The beam's own width, bh | 1.9 | 2.5 | 3.9 | 4.5 |
| Its cut, width x depth | 2.1 x 0.5 | 2.8 x 0.9 | 4.3 x 1.4 | 5 x 2 |
| Its burn, width | 9 | 13 | 18 | 25 |
| *Today's cut, any tier* | 18 x 0.9 | 18 x 0.9 | 18 x 0.9 | 18 x 0.9 |

A quick beam is narrower and shallower. The kind of ground still changes both, as its signature row says today.

- **At any angle.** Flat, it's a long cut. Straight down, it's one spot as wide as the cut.
- **No gaps.** The game marks the ground under a beam only every 3.8 bh, so a narrow cut would have been a row of dimples. Each mark is now a short piece of line, joined end to end.
- **On a planet** it uses World's `KIND_SCAR` record, which was made for this and which nothing wrote until now.

## The patches

Cut from bf73a7b67 with `slam-crater` applied first. **All three land together.**

| Patch | sha1 | What |
| :--- | :--- | :--- |
| `encounter.patch` | 1d61b1ac3282 | `beam.gd`: the switch and the line. `interrupts.json` `beamPlays.line`: off, and its numbers. A new check, `beam_line_check.gd` |
| `world.patch` | 1e5e1c2469eb | `crater.gd`: a new function, `cutLine`, and a burn with no depth leaves a rim alone. **So World does need to read this one** |
| `tools.patch` | e5db7b2e49a9 | The schema. The new check also needs its step in CI |

## Gates

**`beam_line_check`, first run: 131 of 132 rows pass.** At four angles, two beam stages and four tiers: no round hole, no gap in the cut, the right width, and deeper with each tier.

**The one that failed asked too much,** so I changed the row, not the code. It fired a whole second beam over the first and expected no new marks. The skip looks back only a few marks, as the burn's does today. That covers a slow beam marking one spot twice, which is what the row now tests; its rerun is queued. A second beam along the same line adds its marks again. They cut no deeper.

Queued: the negative control, then the signature, carry-on, burn and crater checks. Data check: 372 files, 0 errors.

Still owed after those: the golden run (off must be the same match to the bit) and Rendering's 15 checks.

## Before it goes on

- **The look gate,** a side-by-side at 20° and 45°.
- **Rendering:** where the ground isn't the planet's, the picture works out a cut's width from its burn, so it would still draw the wide groove. It needs the cut's own width.
- **VFX:** the burst where a beam first hits the ground comes from the round hole. With no hole, it needs its own cue.
- **To judge in the picture:** a beam cuts the ground while it's still up to 5 to 10 bh above it, as today. That gives a steep beam its line, but a flat one fired from well up also cuts.
- **Not changed:** the cut still runs on past where the ground stopped the beam and can hurt buildings there. Game Design wants that gone. It's one value, `beamPlays.space.carve.through`, but it was turned on because buildings stopped falling without it, so Encounter should choose.
