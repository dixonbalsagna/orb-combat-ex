# Pick a kind of ground: the call

World, 22 December 2026, on the Executive Producer's ask. For UI (the menu) and World (the call), from [where-a-fight-starts.md](../design/where-a-fight-starts.md) and [rulings-2026-12-22.md](../design/rulings-2026-12-22.md) §5. **A contract: not built yet.** It will ship off (`data/biomes/starts.json`, `enabled false`); off, every match starts as today.

## The call (`sim/world/starts.gd`, `WorldStarts`)

```gdscript
var job := WorldStarts.job(setup)        # setup: the match setup so far (planet, planetGen, planetSize, the dials)
job.step(units) -> bool                  # call each frame until true; a unit is about 20 us, as in SimPlanetLoad
job.kinds() -> PackedStringArray         # the kinds this planet has a fair start of, in the menu's order
job.start(kind, n, opts) -> Dictionary   # {"kind": String, "arena": Dictionary}, or {} when the planet has none
```

| In | Meaning |
| :--- | :--- |
| `kind` | `"lava field"`, `"rift"`, `"folded range"`, `"worn range"`, `"old high ground"`, `"old sea bed"`, `"beds"` (river and desert beds), or `"surprise"` (Game Design's deal), or `"anywhere"` (any dry spot) |
| `n` | which match on this planet, from 0. New match adds 1; Rematch keeps it. It moves the spot and deals the card |
| `opts` | `first` (the first fight of the copy), `two` (two people playing), `mode` (`"duel"`, `"pile-on"`, `"campaign"`) |

**Out:** put `arena` into `setup.arena` as it is. It names the ring and the spot to the last bit (`WorldRingPick.arenaOf`), and the match reads nothing else. **Facing needs no field:** the ring is laid so the good ground is ahead of player one, beyond the rival. The menu shows `start(...).kind`, which for `"surprise"` is the card that was dealt.

**The same on every PC.** It reads the planet only (seed, settings, data), never a match, a clock or the screen; it draws from a seeded stream and uses the sim's own maths.

## A fair start

| | Rule |
| :--- | :--- |
| Stand | Dry ground, both fighters on the same kind, within 2 body heights of each other's height, on less than 45° |
| Ahead, `first` | **45 body heights** beyond the rival: at most 10° up and 20° down, no sharp crest (the slope not turning down by more than 15° in 2.5 body heights). With `two`, beyond both |
| Ahead, otherwise | 20 body heights beyond **each** fighter, at most 15° up |
| Sea | At most a third of the 150 body heights each way along the line. Of three spots that fit, the one with least sea round it |
| Town | Duel: its edge 32 to 100 body heights away. Pile-On: on `"surprise"` a town wins; on a picked kind, the nearest town, however far |

45 body heights is asked of the first fight only, as ruled: asked of every range it would throw most ranges away.

## When a planet has none of a kind

The kind is left out of `kinds()`, and `start` gives `{}`. The menu's own line says so ("This planet has no folded range…"). `"surprise"` and `"anywhere"` always give a start.

## What this planet can fill

| Kind | With the bones and today's plates | Also needs |
| :--- | :--- | :--- |
| Folded range, old high ground, old sea bed, beds, rift | yes | |
| Lava field, worn range | no | the new plates switched on |

Folded range is where the range's own strength bends the beds (the bones' `rangeFrom`).

## How long it takes

**Not measured yet; I'll put the figures here tonight.** Treat it as longer than a frame: show "Looking at the planet…" until `step` returns true. "Surprise me" and "Anywhere" can be chosen before that, and the start is worked out when Start is pressed, behind the loading the planet already has.
