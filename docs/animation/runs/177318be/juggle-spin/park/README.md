# juggle-spin (parked 2026-12-20): a spun broken body tumbles smoothly

A fault in the landed juggle layer (cb9fa3775), found on Simulation's answer about `rot`: a sent body spins at 8 to 16 radians a second, and keeping 0.35 of the **wrapped** angle snapped what is seen by most of a turn each time the angle wrapped. Nothing shows it on main yet (no juggle runs).

`juggle-spin.patch` (sha1 `9f7b7aa6b6e7406285e15b52b0bc9eb9e3ab84c3`), Animation's paths only, no grant:

- The share of the spin is added up tick by tick, so the tumble is continuous. It eases upright on the ground, through a hit pose and through the slam.
- A broken body is solved every tick.
- Two rows in `_test_horde_juggle`; `docs/animation/juggle.md` says the rule.

## Checked

- `_test_horde_juggle` 24 checks, 0 failed. On the old code the two new rows fail: 2.28 radians in one tick, and the hit pose 1.08 radians off.
- Push set passed on the shipped data (68 sections, 11,978 checks) and in Orb's state (68 sections, 11,638). Content screen 0 hits, no CR bytes, applies on main.
