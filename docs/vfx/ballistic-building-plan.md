# Ballistic sends against buildings: the effects plan (2026-12-20)

For Game Design's `rulings-2026-12-19.md` section 2 (a sent body glances, crashes through, embeds or bounces by its energy against the building's strength). Paper only: no build until Simulation's events are on main.

## What exists, and is reused

`building_hit` (with `outcome`, `spd`, `ux`/`uy`, `link`), `floor_hit`, `floors_fall` and `lodge` already reach the hub. `VfxDebris.burst_through` throws glass, steel and chunks back from the face and, unless the outcome stays in (`crack`, `wall`), out of the far side, with a dust puff and a ring at each. The hole decals (`_add_hole`) and the skyscraper floor path already draw an entry hole and an exit hole. Every piece is behind the fighters in depth and every count is halved under reduced motion. So the four outcomes are mostly a new mapping, not new effects.

## The four outcomes

| Outcome | Draw | New work |
|---|---|---|
| **Crash through** (energy at or above the strength) | Entry burst, then the far side: chunks, steel, glass and a dust cloud out of the exit, flying on along the body's path. One burst per building met. | The far-side count scales with `sqrt(energy / strength)` (0.7 to 2.4) and with the sender's tier (a step of 1.15 each), so a base body's hole in a house is small and a top-tier one's through a skyscraper throws a wall of rubble. Today's `heavy` share (0.8 to 1.0) becomes this ratio. |
| **Embed** (half the strength up to the strength) | Entry burst only (the `wall` path: no far side), then a **crater in the face**: a deeper, wider hole decal than a punch, with a dust crown that keeps coming out of the breach for the lodge's seconds (`lodge`'s dust, already there). | The crater decal is the existing hole with a depth ring and cracks running from it; one data row. Cracks stay (Rendering's face cracks). |
| **Bounce** (under half the strength) | A crack on the face and a dust puff at the point; a few chips thrown back along the rebound. No hole, no far side. | The `crack` outcome with a smaller count scaled by speed into the face; the crack decal is Rendering's `fmask`. |
| **Glance** (under 40 degrees) | A short scrape: a thin dust streak and a few chips along the face in the direction of travel, 0.7 of the speed on. | A streak of dust puffs along the face, no ring. |

## Reading and limits

- **Nothing over a fighter.** All of it sits at the building's front depth or behind it, as the burst does now; the crater and the crack are on the building.
- **No new light.** None of the four draws a bright flash. The existing rings are thin and short.
- **A chain.** A body through four skyscrapers makes four bursts in about a second. The first building draws its ring in and out; the middle ones draw dust and chunks only; the last draws the exit ring. That keeps a chain to two rings, inside Legal's one catastrophe-class event rule (RL-246) and the register's one-flash-a-second line.
- **Budgets.** The pool's per-tick spawn budgets (260 and 200) and the puff area cap already hold; the far-side counts above are before them. A crash through at the top tier is the case to read.
- **Both flash modes.** Reduced halves the counts and keeps rings thin. Flash both modes with a scripted four-skyscraper chain at maximum tier (night and noon) before it lands; the look gate takes a side-by-side of each outcome at base and at top tier.

## What I need from Simulation (names, not code)

On `building_hit` (or one event that carries it): an `outcome` of `through`, `embed`, `bounce` or `glance` (the old names keep working for the floor path), `ratio` as energy over strength (the field exists), the sender's `tier`, and for a bounce the speed into the face. Without them I read the old `outcome`, `spd` and `keep` and the new cases fall back to today's drawing.

## Not mine

The body's tumble and the embedded pose (Animation), the camera through the building (Camera), the see-through (Rendering), the strength numbers (World, Combat).
