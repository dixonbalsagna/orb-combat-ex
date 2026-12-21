# Pack landing reads a broken body (rulings 2026-12-21 section 1), park, 2026-12-21

The hole was real: in Orb's state (juggle on), `WorldBrunt.packScope` read a heavy break's body (phase 8) as "any landing", so its launch landing broke buildings by blast at every tier. The fix is one condition.

## The read, on main cd153e109 (HEAD 156f0f470 is docs only), Orb's state (`node tools/orb-state.mjs` on a scratch clone)

A probe: 8 spots beside start-town houses, 2 faces each, a heavy break (`DirHorde._break`, w 3) of a pack body by seat 0, the whole launch flown to its landing. Buildings hurt, whole flight:

| Breaker tier | Breaks | Hurt before | Lost before | Hurt after the fix | Lost after |
|---|---|---|---|---|---|
| 1 | 16 | 142 | 0 | 0 | 0 |
| 3 | 16 | 238 | 1 | 8 | 1 |
| 4 | 16 | 280 | 2 | 10 | 2 |

Before, `packScope` returned 0 for all 16 at every tier (phase 8). After, it returns 1 at tier 1 and 2 at tier 3, 0 at tier 4. About 9 buildings hurt per tier 1 break before, none after. Few were lost outright (the landing damages, a house falls on repeat); the damage is the town-flattening 12-11 section 1c forbade, by the blast. Tier 3 and 4 numbers after include a body entering a building and, at tier 3, what its bowl reaches. The probe cannot tell the bowl from a body's own entry, so the exact bowl bound is the check's row below (DRIVE DOWN, crater read).

## The fix

`sim/world/brunt.gd` `packScope`: a phase 8 body reads as a phase 6 one (`f.hd.phase != 6 and f.hd.phase != 8`), by the tier of `by`, the seat that sent it. Nothing else changes:
- `packArea` is only called from the launch landing and slide in contact.gd. The juggle's own soft landings and the slam (`sim/core/juggle.gd`) never call it, so they stay as now.
- `_splash` reads the same scope, so a broken body's flight into a building at tiers 1 and 2 splashes none beside it, as a felled body's.
- Rule off (data/biomes/packland.json `enabled` false, main): `packScope` returns 0 before it reads the phase, so main is bit-identical.

Not in this park (waits for after the copy, rulings 12-21 section 1): the slam's crater by the slammer's tier (Simulation's juggle.gd, a grant), the house fall rule for a slam through a roof.

## Checks

`pack_land_check.gd` gains a section "a broken body's landing reads as a felled one's" (juggle on by the setup, `PLAY_J`):
- rule off, a broken body's landing damages buildings, as any landing (the hole), 124;
- tier 1 broken: none damaged, crater as it was; tier 3 broken: 0 outside the bowl's reach (15 damaged); tiers 1 and 3 hit the same buildings as a felled body's landing; tier 4 the full area as a felled body's;
- tier 1: 8 real heavy breaks (`DirHorde._break`) beside houses, buildings hurt by the whole flight: 0.

`tools/world-checks.json`: `pack_land_check` 47 to 70 s (measured 68 s with startup, below normal).

| Run | Result |
|---|---|
| pack_land_check, main data state, without the fix (the new rows) | 4 failed: tier 1 49 hurt, tier 3 60 outside the bowl, tiers 1 and 3 differ from a felled body's, 8 real breaks hurt 79 |
| pack_land_check, main data state, with the fix | 0 failed |
| pack_land_check, Orb's state, with the fix | 0 failed |
| brunt_check, collateral_check, roof_send_check, both states | 0 failed |
| `node tools/world-checks.mjs --verify` | ok, 130 |

Parity golden: not run; with `packland.json` off (main) `packScope` leaves at its first test as before, and Orb's state has no golden. Netcode's lan_check rows turn the juggle off for the pack-landing control by the setup, so they read the felled path as before.

## Apply

    git -c core.autocrlf=false apply docs/world/pending/pack-landing-broken/pack-landing-broken.patch

Touches `sim/world/brunt.gd`, `sim/world/tools/pack_land_check.gd` and `tools/world-checks.json`; no data change, no grant. 0 CR in the patch.
