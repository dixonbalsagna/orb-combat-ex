# Park: find-maker (VFX, 2026-12-19)

G2 of the glow plan (`docs/ep/proposals/glow-and-transformations-plan.md` part 1; Game Design's rulings-2026-12-19 section 11): a whole glow made from a planet's seed, always inside the limits, reaching further for a longer story. Design, dials and limits: `docs/vfx/finds.md`. The sheet of twenty: `docs/vfx/img/finds/sheet.jpg` (the energy toy's neutral mannequin, no fighter; the toy's shader, not the game's).

## What is in the park

| File | What |
|---|---|
| `apply.patch` | 7 files, VFX's own, all new but the check: `render/vfx/look/find_maker.gd` (+`.uid`), `data/look/find.json`, `data/look/energy-limits.json`, `tools/schemas/vfx-look-find.schema.json`, `vfx-look-limits.schema.json`, and rows in `render/vfx/tools/effects_check.gd` (`_finds`) |
| `grant-tools-schema.patch` | Tools' two files: `tools/schemas/map.json` (two entries) and `tools/fixtures/cases.json` (eight cases) |

Both `git apply --check` clean on `c703251a8`. Nothing is wired into the game: no screen shows a find yet, so there is nothing to see in a match and no look gate.

## Checks

`effects_check` passes (1455 ok, 0 failed, 0 script errors), with the new rows: the same seed and reach give the same find and the next seed another; fifteen finds match a recorded digest (`540da505acb172de`), so a machine that makes them differently fails; 2,000 finds (500 at each of four reaches) none outside the limits and every one loads into the glow as made; more layers, wider sliders and rarer entries at a longer reach, common only at the shortest; a second-batch entry only at a long reach; a tighter cost limit is still held; the red rule sees a red palette. `validate` 0 errors, `--self-test` 10727 of 10727 with the grant.

**The digest was reproduced across separate runs on this PC only.** CI runs `effects_check` on another machine and is the real test of "the same on every machine".

**Re-parked 2026-12-19 on Tools' reading of the grant:** the limits schema now refuses a looser file, as its description says. Bounded at the spec's values: `cost.max` 120, `cost.other` at least 1, each listed cost at least its value (shell 4, sparks 18, lightning 12, cloud 12, smoke 12; the five keys are required, so one cannot be dropped), `rewindTimes` at least 2, `colour.redShare` 0.78, `redAbove` 0.55, `redRatio` at least 0.45, `drawn.lightCap` 0.94, `drawn.floorPx` at least 6. Loosening nine of them in a scratch copy gave nine errors; the real file passes. The fixture case for a loosened red rule is Tools' to add.

## Left open

- **Names** (G4, Narrative) and **the finds table by story length** (G3, Game Design): the maker takes the reach as a number.
- **A find can change when the catalogue grows** (the alpha adds entries). If a story card promises a find, the card should keep the profile itself, not the seed alone.
- **At reach 1 many finds fill the preview's whole box** (size to 3, a cloud or filaments layer). In the game the shader holds an aura to one body height past the outline, the toy does not; worth an eye from Art before G3 sets the top of the dial.
- **The cost units are the spec's relative ones**, not milliseconds (Performance's).
