# A hit body meets a building: four sounds (plan)

Audio, 2026-12-20. A plan for Game Design's [rulings of 19 December](../design/rulings-2026-12-19.md), section 2 (re-ruled 20 December): a body sent by a hit glances, crashes through, embeds or bounces at a building, by its energy against the building's strength. Nothing is built or measured yet. All numbers are first values. Low and chunky (Orb, 2026-10-16), never tinny.

**Today:** `scene_cues.json` already sounds a building by what happens to it: `build.hit` (a crash, by the building's height and by outcome), `build.glass`, `build.crack`, `build.floors` and `build.fall`. A body through a building wants more than one of those, in an order the player can hear.

| Outcome | Sound | New? |
| :--- | :--- | :--- |
| **Crashes through** | for each building: the crash by its size (a house small, a skyscraper huge, as `build.hit` already scales), then its glass and floors as they happen. A **run of buildings** is a run of crashes, each one a little quieter as the body slows (the energy it keeps), with **one** low rush under the whole run, not one a building. The last building's fall, when it falls, is `build.fall` as today | the crash by size is reused; **new: `build.through`**, a heavy tearing crash with a grainy debris tail, to sit under `build.hit` |
| **Embeds** | one deep impact and the stone cracking round it, then silence while the body is held. A low creak as it slides out at the end | **new: `build.embed`**, a very low thump (about 45 to 90 Hz) with grit, longer than a slam; the crack is `build.crack` |
| **Bounces** | a thud and a knock: the fight's heavy hit, lower, with the building's dent trim (`build.hit` "dent"), louder with the speed into the face. A second bounce is quieter, as its rebound is | reused |
| **Glances** | a short scrape and a light knock: a quick low hiss with `build.hit` "crack" trim | reused plus **new: `build.scrape`**, small |

## Keeping it readable

- A crash through is one rush plus a crash a building, at most 2 voices at a time (the existing `build.hit` cap), the rest of a long run folding into the first two.
- The embed and the bounce take the slam's rank (64) or under, never over the rear warning (66).
- Nothing ducks the mix.
- Hits and falls the body makes at the same tick keep their own sounds. A bounce off a face is not also a landing.

## What I need from Simulation and World

The `building_hit` event, which already carries `outcome`, `x`, `h` and the building. For each impact, new outcome words and two numbers, in the sim's usual shape:

| Field | What |
| :--- | :--- |
| `outcome` | "glance", "through", "embed", "bounce" (new words; today's "punch", "wall", "crack", "dent" stay for fighters' blows) |
| `k` | the body's speed into the face, in units a second (for the bounce's level) |
| `n` | for "through", the place in the run (1, 2, 3...) |
| the building | its strength class (house 1, low tower 5, skyscraper 15), if it is not already readable from its height |

## How it ships

- A `body` block in `scene_cues.json` or a new `building_impact_cues.json` with its own `enabled`, behind the sim's own switch, and a Tools schema grant.
- Checks on real voices: one sound for each outcome, the voices of a run of four buildings within the cap, the rank under the rear warning, a bounce's level rising with its speed, silence when the sim says none.
- A clip off the game's players for Orb: a body through three buildings, an embed and a bounce.

## Open

- **Orb to judge, once heard:** does the crash through feel as big as sending someone "straight through a skyscraper"? Is the embed's deep thump clear without being a second slam?
- **Waits on** Simulation's interface: the outcome words and the two numbers.
