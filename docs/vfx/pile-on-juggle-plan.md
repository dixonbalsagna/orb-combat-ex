# Pile-On juggles, slams and beams: the effects (VFX plan, 2026-12-20)

For Game Design's `docs/design/rulings-2026-12-20.md` sections 2 and 5. A plan only; nothing is built. It waits on Simulation's and Encounter's events.

## Reused from duels, with nothing new to draw

| In Pile-On | What already draws it |
| :--- | :--- |
| A heavy or charged break (`DirLaunch`) | The launch streak, wall slam and ladder dust, glass and rubble |
| A broken body landing, bouncing, skidding | `earth.gd`: chips and dust by biome from `land` and `bounce`; `water.gd`: the splash |
| The slam's crater | The `crater` event: dust, rocks, the ground marks and cracks |
| Juggle hits | The hit spark and the blow's own impact, by weight |
| Charged strikes | The one ladder and its flash |
| Beams and the signature | The beam, its carve, scar, ground effects and the sliver shedding off a body in it |

Pack bodies are launched fighters in the sim, so most of this should work the day their flight does. **To verify** on Simulation's first build: that a broken pack body sends `land`, `bounce` and `splash`, and that the effects' per-slot state covers slots past the two seats.

## New

1. **The slam.** The spike down: three short streaks along the drop, and at the ground a taller dust crown and a few more rocks than a landing of the same size, scaled by tier. No ring of light and no screen effect: the weight is dust, rock and the crater.
2. **The juggle's line.** Each re-hit draws two short streaks along the body's new line (Orb: every blow has a line). The streaks are the pack fall's, already in `data/vfx/horde.json`.
3. **Off a wall.** A dust burst and chips thrown along the wall's face, from the `ricochet` event. VFX draws nothing for that event today, so duels gain it too.
4. **The ground window's blows:** a small dust puff under the body. Nothing else.

## Limits and both flash modes

- **No new burst of light.** Everything above is dust, chips and thin streaks. The hit sparks stay as they are and keep asking the shared flash limiter; with "Reduce flashing" on (the default) a refused burst draws its calm form.
- **Many at once.** Two players and several bodies can make a lot of hits a second. New effects get caps in `data/vfx/horde.json` (`slam`, `juggle`, `rebound` groups): a number alive, oldest dropped, halved in reduced motion, scaled by quality.
- **Budgets:** the existing debris pool; no new pool.
- **Before landing:** the flash reading of a Pile-On juggle-and-slam clip and a beam into a crowd, both modes; the side-by-side (ADR 0010); Performance's frame time with a stage-6 beam in a city crowd.

## Needed from others (through the EP)

- **Encounter or Simulation:** an event or cue that says a landing was a **slam** (the body's slot, place and tier), so it is not drawn as an ordinary landing; the `ricochet` event on a pack body's rebound; the juggle hit's new direction (the sent body's velocity is enough if the body is a fighter slot).
- **Animation:** nothing.
