# Can a fighter's size change? (Simulation, paper note, 2026-11-30)

Orb asked whether a made fighter could grow with each transformation, with smaller steps near the top (`docs/ep/vision.md`, 2026-11-30). **Short answer: yes, deterministically, with the game's own fighters exactly as they are today.** No runs were made for this note.

## The body height has two jobs today

`BH = 75` is copied into about 20 shipped files. It means two different things:
- **The world's scale.** In `sim/world/` (settlements, lanes, terrain, plan, structures, wrecks, ground, brunt), the planet is built for fighters 75 units tall: a storey is 150 (2 BH) and rubble is 0.5 to 4 BH. **This stays 75.** A big fighter doesn't grow the city.
- **Distances in the fight.** In `sim/director/`, these are bands, give and leash, knock-back, charge flight, beam stand-off and flee's `energy.beyondBh` (937.5). These measure the space between fighters, which the camera and the pacing are tuned to. **They stay in world units too.**

Only the handful of numbers that *are* the body would follow a fighter's size.

## What would follow a fighter's size `s`

| What | Today | Where | With size |
| :--- | :--- | :--- | :--- |
| Shot hit area | `bodyR` 40 | `data/fight/shots.json`, `SimShots` | × the target's `s` |
| Beam hit area, chest height | `bodyR` 40, `CHEST` 36 | the beam trial (`beam_space.gd`); `SimCross` | × the target's `s` |
| Hiding's chest | `CHEST` 40 | `hiding.gd` | × `s` |
| How close bodies stand; melee reach | `offset` 58, `minSeparation` 45, `reach` 68 | `data/combat/templates.json` `contact` | offset and separation × the pair's mean `s`; reach × the attacker's `s` |
| Grab reach (the 0.6 BH rule) | `give.lightReachBh` 0.6 BH past the contact offset | `grapple.gd`, `brawl.gd` | × the grabber's `s` |
| A body's centre over its feet | `y + 0.5 BH` | `brawl.gd`, `blur.gd` | × `s` |
| Distance from a building's face | `faceMarginBh` 0.5 | `data/combat/depth.json`, `depth.gd` | × `s` (the body's half-width) |
| Rolling radius when tumbling | `spin.bodyR` 60 | `data/biomes/contact.json`, `world/contact.gd` | × `s` |
| Camera framing | `BODY_H` 75; the view's `HEIGHT` 90 with hair | `render/camera/camera_params.gd`, `fighter_view.gd` | the top of the frame and the view scale × `s` (Rendering's) |

These **stay as they are**: bands, flee ranges, the depth cap (`maxBhPerSec`), launch and knock-back distances, beam lengths, and everything in `sim/world/`.

**The golden.** Multiplying by exactly 1.0 changes no bit in float64. So if every site multiplies its number by `s`, the game's four fighters at `s = 1.0` play bit for bit as today. The new field joins the hash only on a fighter whose size isn't 1, so the golden doesn't move.

## How to do it deterministically

- **Data:** `size` in a fighter's data: a table, one number per form, written out in full (for example `[1.0, 1.08, 1.14, 1.18, 1.2]`). The character toy works out a made fighter's table when the fighter is made, with steps that shrink each form. In the match it's a table look-up, with no `pow` and no draw.
- **In the match:** `Fighter.size` eases to the new form's number over the transformation's own ticks, at a fixed step each tick, so nothing pops. If the rival is too close while a fighter grows, the existing separation rule pushes them apart over the same ticks.
- **Who owns what:** the switch follows the house pattern (data switch, setup key, `S.sizeOn`, hashed only when on, in the replay hash only when on). The body sites above belong to me, Encounter and Combat (`brawl`, `grapple`, the beam trial), World (`contact`), Rendering and Camera (view scale and framing), VFX (aura and trail sizes read `BH` today), and UI (anchors read `HEIGHT`).

## Rough size

- **Simulation:** one window, about 300 to 400 lines: the field, the ease, the hash, data and schema, and a check (four fighters at 1.0 play the golden; a fighter at 1.3 stands, grabs and is hit by his size; growth beside a building or a rival never overlaps).
- **Other owners:** about 15 to 20 body sites as grants in Encounter, Combat and World.
- **The view:** a Rendering window for the scale and the framing.

That's two or three windows in all, across five or six owners.

## Bounds I'd set

- **Schema: 0.85 to 1.3.**
  - At 1.3 a fighter is 97.5 tall, still under a 150-unit storey.
  - Two 1.3 fighters stand 75 apart instead of 58.
  - The shot hit area grows about 30% in radius, so 70% in area. That is the balance cost of growing.
- **Recommended for transformations: 1.0 to 1.2.** The first form is always 1.0. Each step is smaller than the last.
- **A lever for Game Design.** If being bigger is too easy to hit, hit areas can follow size at half rate (`1 + 0.5 × (s − 1)`) while the look follows it fully. That's a data choice, not a code change.
