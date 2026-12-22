# Rumble: a body meets a building (Controls, 2026-12-21)

The meet (`sim/core/meet.gd`, switched off on main) sends one `building_hit` per meeting with its outcome as text. Nothing shook for it: the landed impact rumble reads `building_fall` (both pads) but no `building_hit`. This maps it, under the same `switches.hapticImpact`. With the meet off no event carries an outcome, so nothing changes.

| The meeting | The one who is the body | The one who sent it | How it should read |
| :--- | :--- | :--- | :--- |
| Through | `meet_through`: 0.85 for 40 ms, then 0.5 for 50 ms | `sent_through`: 0.45, then 0.25 | a crash that keeps going |
| Embed | `meet_embed`: one slam, 1.0 for 110 ms (the heaviest) | `sent_embed`: 0.55 for 80 ms | stopped dead |
| Bounce | `meet_bounce`: 0.75, then an echo 0.4 at 90 ms | `sent_bounce`: 0.38, then 0.2 | a knock and its rebound |
| Stop | `meet_stop`: one dull thud, 0.55 for 55 ms | `sent_stop`: 0.28 for 45 ms | it just ends |
| Glance | the bounce at half weight | the same | a scrape |

(Figures are the low motor. The body's also has a little of the high motor on the first pulse; the sender's has none.)

- **One shake per body and building.** A body sliding down a wall can send `building_hit` nearly every tick; it is felt once, and again only after a quarter of a second off that building.
- **No distance limit.** Whoever sent a body feels it meet the wall however far off it is. A pack body nobody sent is silent.
- **Scaled by the speed it came in at** (2,500 or more is full, never under half).
- **Same rhythm for both players, about half the weight for the sender,** so the two are learned as one thing.
- **The body's impact plays over a `building_break` on the same tick** (`overrides`). The sender's echo never pushes anything off: a blow they are taking comes first, and a building that falls on their meeting is what they feel.
- **Who sent it** is the event's `owner` (Simulation's one line in `meet.gd`). Unknown is told to the body alone; nobody is guessed. A pack body has no pad, so a Pile-On send is the sender's alone.
- **Known gap:** a pack body knocked (not broken) into a face keeps no sender, so nobody feels it. Encounter's, if wanted.
- Not felt in a pad yet: the shapes are checked against the plan and the real call, and no person has held them.
