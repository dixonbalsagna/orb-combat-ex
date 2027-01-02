# Pick a kind of ground: the call

World, 22 December 2026, on the Executive Producer's ask. For UI (the menu) and World (the call), from [where-a-fight-starts.md](../design/where-a-fight-starts.md) and [rulings-2026-12-22.md](../design/rulings-2026-12-22.md) §5. **Built, and off** (`data/biomes/starts.json`, `enabled false`); off, every match starts as today.

## Read at once: the first fight's start, worked out ahead

The match does not search. `data/biomes/starts-baked.json` (for the planet change, `starts-baked-new-planet.json`: `starts.json` `set` picks the file and the hand picks with it) holds the answer for planets 1 to 12 at medium size, and for the planets the game can draw (`world.json`'s pool) at every other size offered, and `WorldStarts.baked(setup)` reads it in a few milliseconds, no ground read. The game asks it in one place (`render/core/main.gd`, `_start_part`), for the planet a match will play, so Start, New match, Play again and a network host all get the same arena, and it travels in the setup.

It gives `{}`, and the match starts as today, when: the switch is off; the setup already names an arena; the planet is not in the file, or has no start there; it is another generation, or a dial is set; or the ground's data has changed since the bake (the file keeps a hash of it).

- **After a change** to the planet generator, the far places, the lakes or the search in `starts.json`: run `sim/world/tools/starts_bake.gd` (a few minutes). All of them are worked out again (`--sizes-only` keeps medium's entries to the byte and works out the other sizes).
- **`starts_baked_check`** fails on a file read on other data, and runs the search again for planet 7 and one other planet that moves with the day (`-- --all` for all twelve).
- The file was read with the trench on. If the copy goes without the trench, bake again with `-- --trench=off`.

**The sheet's kinds are worked out ahead too.** The same file holds, for each of the twelve, every kind's spots with each arena to the bit. `WorldStarts.job(setup)` comes back `done` for them: all the kinds are there on the first frame, nothing is searched, and `start(...)` answers as the search would (`starts_baked_check` asks both the same thing for every kind, six matches and five sets of options). The same rules refuse a stale file. `job(setup, true)` searches anyway; the bake and the checks use it. **Any other planet, size or dial is still searched**, with the wait below.

**A line that fails its throw on another size is dropped** (`starts.json` `throwOut`, 25 December): Big planet 7's, where a tier 4 throw back hit a wall at 1,649 units a second. No untried line takes its place: that planet has no first-fight start at Big.

**A Pile-On not hand-picked starts by the nearest good town** (the rooftop-smash start, `WorldBrunt.roofStart`), and since 25 December only on clear ground: no standing building within three body widths (`roof.json` `clearBodies`) to either side of either seat in the fight. The spot is picked as before; if it is tight it moves along the ground to the nearest that is clear, within 20 body heights (`clearReachBh`), and only with none there is the best clear spot taken instead. The arena spots themselves were all clear when counted (194 on the drawn planets, Medium and Big); after a rebake run `starts_baked_check.gd -- --only-clear --clear`.

**Some planets take a later start** (`starts.json` `throwPick`): planets 1, 3, 4, 8, 9 and 10. Each pick is the folded range's start of that number, found by throwing from it at all four tiers, both ways, from the entrance's holes. Planets 1, 4, 8 and 10 take one because their own first-fight lines ran over ice.

**Surprise me may have its own scene** (`starts.json` `dealSpot`): a line the deal gives a card on a planet in place of the card's own spots. Today one: planet 4's folded card is the snow ground under the evening sky, the planet's first start before the rule that a kind's ground must show its rock. That rule binds a kind picked by hand, not the deal. A hand pick keeps its own spots. It is served where the planet's baked spots are (the ground's data unchanged, the trench as read), to a searched job and a filed one alike, so two PCs draw the same.

## The call (`sim/world/starts.gd`, `WorldStarts`)

```gdscript
var job := WorldStarts.job(setup)        # setup: the match setup so far (planet, planetGen 3, planetSize, the dials)
job.step(units) -> bool                  # call each frame until true; a unit is about 20 us, as in SimPlanetLoad
job.kinds() -> PackedStringArray         # the kinds this planet has a fair start of, in the menu's order
job.start(kind, n, opts) -> Dictionary   # {"kind": String, "arena": Dictionary}, or {} when the planet has none
```

| In | Meaning |
| :--- | :--- |
| `kind` | `"lava field"`, `"rift"`, `"folded range"`, `"worn range"`, `"old high ground"`, `"old sea bed"`, `"beds"` (river and desert beds), or `"surprise"` (Game Design's deal), or `"anywhere"` (any dry spot) |
| `n` | which match on this planet, from 0. New match adds 1; Rematch keeps it. It moves the spot and deals the card |
| `opts` | `first` (the first fight of the copy), `two` (two people playing), `mode` (`"duel"`, `"pile-on"`, `"campaign"`) |

**Out:** put `arena` into `setup.arena` as it is. It names a whole ring of the planet and the spot on it to the last bit (`WorldRingPick.arenaOf`), and the match reads nothing else. The match gives that ring a field line, as it does its own, so the swinging ring works. Run the call with the `planetGen` the match will use (3 with the tile ground). Start the first fight at tier 3 (`startTier`). **Facing needs no field:** the ring is laid so the good ground is ahead of player one, beyond the rival. The menu shows `start(...).kind`, which for `"surprise"` is the card that was dealt.

**The same on every PC.** It reads the planet only (seed, settings, data), never a match, a clock or the screen; it draws from a seeded stream and uses the sim's own maths.

## A fair start

| | Rule |
| :--- | :--- |
| Stand | Where the match stands them, 12 body heights apart. Dry ground, both fighters on the same kind, within 2 body heights of each other's height, on less than 45°. **Both open on the ground:** the hovering start (ground under the two more than 80 units apart) waits for more than these 2 body heights on a picked ring, so no picked start has one fighter in the air (22 December; `WorldPlanetWorld.openingHover`; `starts_baked_check`'s row, entrance skipped and played). The same 2 body heights apply to every ring a setup names, so also to a run's next fight and a campaign stage, which nothing checks for level: past it, the lower one hovers |
| Ahead, `first` | **60 body heights** beyond the rival (a tier 3 throw passes 45): nothing on them throws a tier 3 skid into the air (with the trench's `stayDown`, no hop higher than the trench is deep; without it, Game Design's height test), and at most 10° up. Downhill counts, but the ground never falls away from the rival faster than the throw descends (19°, `first.fallDeg`): a body thrown over such ground never meets it and flies the whole line. With `two`, beyond both. **If no spot is clean, `start` gives `{}` and the match starts as today.** Only the folded range is read this far: ask `first` of `"folded range"` |
| Ahead, otherwise | 20 body heights beyond **each** fighter, at most 15° up |
| **The rock can be seen** | A start counts only where its card's rock shows (the EP, 22 December): none of the line between the two, and at most a quarter of the ground 12 and 30 body heights each way (on the line and 6 to each side), is under water, ice or snow. A town is kept off by the rule below. A kind with no such spot is "Not on this planet" (`starts.json` `seen`) |
| Sea | At most a third of the 150 body heights each way along the line. Of three spots that fit, the one with least sea round it |
| Town and lake | No town or lake on the lines: the match levels the ground for the one and cuts the other, which the call would not have read. Nor a far place's building: its lot levels the ground well past the town's edge, so the call reads where the plan puts each one |
| Town | Duel: a spot whose nearest town is 32 to 100 body heights off, when one fits. Pile-On: of the kind chosen or dealt, the spot nearest a town |

The long line is asked of the first fight only, as ruled: asked of every range it would throw most ranges away.

## The ground the call reads

It reads the planet's own surface for the first pass, then checks what it kept on the field grid, which is what the match stands on. The two differ by several body heights in places, so a start is only given after the second pass.

## When a planet has none of a kind

The kind is left out of `kinds()`, and `start` gives `{}`. The menu's own line says so ("This planet has no folded range…"). `"surprise"` and `"anywhere"` give a start without `first`. Whenever `start` gives `{}`, the caller starts the match as it does today; nothing loops or fails.

## What this planet can fill

| Kind | With the bones and today's plates | Also needs |
| :--- | :--- | :--- |
| Folded range, old high ground, old sea bed, beds, rift | yes | |
| Lava field, worn range | no | the new plates switched on |

Folded range is where the range's own strength bends the beds (the bones' `rangeFrom`).

## How long it takes

No time wherever the planet is worked out ahead: planets 1 to 12 at medium size, and the drawn planets (`world.json`'s pool and its fixed planet) at every other size offered. Elsewhere, tens of seconds: 20 to 37 s in runs made while the development machine was busy, so **not a valid measurement**, and too long for a menu as it stands. It is spread over frames, but a single step has taken up to 0.18 s, a visible hitch. Show "Looking at the planet…" until `step` returns true. "Surprise me" and "Anywhere" can be chosen before that, and the start is worked out when Start is pressed, behind the loading the planet already has.
