# A slide rides a steeper lip (on the shelf)

World, 22 December 2026, on the Executive Producer's ask. **Only for Orb's copy, and only if the trench misses it** ([the-throw.md](../../../combat/the-throw.md) section 6: on today's ground, 4 of 12 big throws catch on their own furrow). With the trench in it isn't needed: the trench leaves the body's own way as it was.

**The number:** `data/biomes/contact.json` `leave.wall`, 1 (45 degrees, main) to 1.25 (51 degrees, Orb's state). Combat measured: four of the five wall endings go.

**What else it reads:** it is the one wall line for every ground slide, not only the throw's: the slide after a knock-back, and the bump against a crater rim or a rubble heap. A rise between 45 and 51 degrees would be ridden instead of stopping the slide, and a fast body can leave the top of one.

**The files**
- `furrow-wall.patch`: the helper the network checks call (`WorldContact.setWall`; nothing else calls it) and `1.0` written as `1`, so the trial-switch check can compare it. Same value, same data hash.
- `grant-netcode-trial.patch` (Netcode's file): wanted in the same push as the row.

**The row** (`tools/trial-switches.json`, the Executive Producer's to add)

```json
{"id": "furrow_wall", "what": "A sliding body rides over a steeper lip, so fewer slides catch on the groove they have just cut.", "owner": "World (docs/world/pending/furrow-wall)", "file": "data/biomes/contact.json", "path": ["leave", "wall"], "from": 1, "to": 1.25}
```
