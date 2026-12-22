# A hit body meets a building (plan and as built)

Audio, 2026-12-20, built 2026-12-21 (see "As built" below; nothing has been heard on the final cut yet). A plan for Game Design's [rulings of 19 December](../design/rulings-2026-12-19.md), section 2 (re-ruled 20 December): a body sent by a hit glances, crashes through, embeds or bounces at a building, by its energy against the building's strength. The plan below is as first written; all numbers are first values. Low and chunky (Orb, 2026-10-16), never tinny.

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

## The cue (Simulation's, [projectile-meet.md](../architecture/projectile-meet.md))

One `building_hit` event for each meeting, with `actor` the sent body, and: `text` the outcome (glance, through, embed, bounce, stop), `k` the speed into the face, `spd` and `spdOut` before and after, `amount` the ratio of energy to strength, `tier`, `side`, `n` the place in a run of throughs (1 for the first, 0 otherwise), `cls` the building's class (0 house, 1 low tower, 2 tall tower), `dur` an embed's hold in seconds, and `x`, `y`, `z`. That is everything the plan asked for, so nothing more is needed.

How the sounds read it: the crash's size from `cls` (and the building's own height, as today), a run's later crashes quieter by `spdOut / spd`, the bounce's level from `k`, the embed's creak after `dur`. A stop is the bounce's thud at its lowest. Today's building events use `outcome` for blows and wrecks, and this one uses `text`, so the mapper reads `text` when the event carries `k`.

## How it ships

- A `body` block in `scene_cues.json` or a new `building_impact_cues.json` with its own `enabled`, behind the sim's own switch, and a Tools schema grant.
- Checks on real voices: one sound for each outcome, the voices of a run of four buildings within the cap, the rank under the rear warning, a bounce's level rising with its speed, silence when the sim says none.
- A clip off the game's players for Orb: a body through three buildings, an embed and a bounce.

## Open

- **Orb to judge, once heard:** does the crash through feel as big as sending someone "straight through a skyscraper"? Is the embed's deep thump clear without being a second slam?

## As built (21 December, on main's walls, projectiles, meet and sends)

The numbers are in `audio/data/scene_cues.json`: the `body` and `rubble` blocks. With the walls and meet off (main and every build today) the sim sends no meeting and nothing in `body` is read.

- **The meeting.** `AudioScene._meetings` reads SimMeet's `building_hit` (the ones with `cls` 0 to 2; the older ones carry `cls` -1 and sound as before): at most one of each outcome a body a tick, at most **3 bodies a tick** (the hardest first), a pack body 6 dB quieter. The glass, cracks, floors and the fall still come from the building's own events.
- **One sound a contact.** A body sliding down a wall sends `building_hit` on nearly every tick (27 glances in half a second in a played Pile-On). The same body on the same building is heard **once**, until it has let go for 15 ticks (a quarter of a second; `body.again_ticks`). A crash through or an embed is still heard after lighter ones, because the wall gave way.
- **By force.** The building's class sets the level and pitch (house lightest and highest, tall tower biggest and lowest), plus 3 dB for each doubling of the speed over 1,500 units a second (held between -9 and +3), and a harder hit is also a little lower in pitch. A crash goes by the whole speed it came with, so the later buildings of a run, hit slower, get quieter by themselves.
- **By material.** The sim has no material, so it is the class's: a house is **timber and tile** (`build.timber`), a low tower **concrete** (`build.slab`), a tall tower **steel** (`build.steel`, a low groan). It sits 5 to 7 dB under the blow. If World ever gives a building a material, the table keys on that instead.
- **Through:** the crash (`build.hit`), `build.through` under it, the material, and one low rush at the first building of a run. **Embed:** `build.embed`, a crack, the material, and a quiet creak after the hold. **Bounce:** a lowered heavy thud, a dull crash, the material. **Glance:** `build.scrape` and a light crash. **Stop:** one low thud and the material.
- **Roof.** A send that comes down on a roof just stops there and **no event says so**, so Audio reads it from the bodies: one that was sent (a send's rush, launched, juggled or knocked down), coming down at 900 units a second or more, now stopped on a roof. A low thud and the roof's material. Pack bodies keep the horde's own landing sounds. A launched flight does not stop on a roof today (it passes through), so it says nothing there.
- **Measured** (before the limiter): the biggest crash through a tall tower is -11.6 dB in its loudest quarter second and the embed -12.6, against -10.9 for a heavy launch with a building falling; a bounce -13.2 against -13.6 for a plain heavy hit.
- **Captions:** the crash keeps `[building hit]`; the embed adds `[wall smash]` (class `build.embed`); the roof thud `[roof hit]` (class `build.roof`). UI's lines to agree.

## Big slabs landing (`rubble_land`, VFX's plan)

VFX's plan ([ballistic-building-plan.md](../vfx/ballistic-building-plan.md), its High-tier addendum) sends a cue for each big piece's landing: size class, material, weight, x, y, tick. It is presentation only (nothing of it is in the sim), so it comes through the host, not the sim's events. **Audio's side is built and waits for the caller:**

- `AudioCues.rubble_land(size, material, weight, x, y)`, told on the tick the picture lands the piece. `size` 0 to 2 (small, middle, big), `material` "concrete", "steel", "timber" or "glass" (anything else sounds as concrete), `weight` 0 to 1 within the size. It sounds on the next tick.
- **Cap: 2 landings a tick**, the biggest and heaviest first; the rest of that tick are dropped (not queued). The voice class `build.rubble` holds at most 3 at once. A tall tower drops 3 to 8 slabs over its fall, so almost all of them are heard.
- A bigger slab is louder and lower (about -13, -11 and -8 dB at sizes 0, 1 and 2). The biggest stays 5 dB under the building's own fall and ranks under it (38 against 72), so the fall is still the event.
- **VFX to confirm:** the sizes as 0 to 2, the material names, and that both tiers send the same landings (their plan says the big pieces are identity).
