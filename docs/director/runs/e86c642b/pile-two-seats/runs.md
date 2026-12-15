# Pile-On with two players: the new pack against the old

Encounter, 2026-12-15, for the EP and Game Design, before tonight's co-op on `e86c642b`.

**The tree:** `e86c642b6`. **Orb's state** is `tools/orb-state.mjs` on it (28 keys of 25 rows). With it on, bodies past 19 body heights fly flat out (`farFlatOut`) and the entrance eases over its last 8 ticks.

- **"New pack"** is the tree's own `horde.json`: Game Design's 14 December numbers. Body speeds are 0.35, 0.3 and 0.35, and a felled place refills after 30 ticks at 2.0 times flat out.
- **"Old pack"** is the same tree and state with only those numbers put back: speeds 0.8, 0.7 and 1.0, refill after 2 ticks at 3.2, and in Orb's state `farFlatOut` and the eased entrance off (`oldpack.py.txt`).

**The probe:** `pile_two.gd.txt`. Two seats at Medium, both played by the mixed pad from my one-seat read: it closes in, presses four times a second (X 60%, Y 20%, B 20%), and guards or dodges half the blows it sees coming. Seeds 1001 to 1008, run to the end. One Godot at a time, below normal priority, headless, with a fresh data folder each run. The summaries are from `ps_sum.py.txt`.

## Orb's state (what Orb plays tonight)

| Per player | New pack | Old pack |
| :--- | ---: | ---: |
| Pack blows landed a minute | 6.0 and 7.2 (4.4 to 10.2) | 17.4 and 17.7 (14.6 to 19.6) |
| Wind-ups begun a minute | 31 | 55 |
| Wind-ups that came due (hit, guarded, dodged, blocked, missed) | 40 and 43% | 62% |
| Health lost in a run | 9 and 10% | 24% |
| Knocked down | never | never |
| Run length | 6.26 min (6.14 to 6.40) | 6.23 min (6.09 to 6.38) |
| Bodies felled a minute (both players) | 80 | 81 |
| First 1.7 minutes, blows that came due on both | 32 (20 to 43) | 106 (99 to 114) |

### Do they circle the pair or hang back?

They circle. The bodies that are in the fight sit close in both packs:

| | New | Old |
| :--- | ---: | ---: |
| Under 2 body heights from their player | 49% | 51% |
| 2 to 4 | 47% | 43% |
| 4 to 8 | 4% | 5% |
| 8 or more | 0% | 0% |
| No body of anyone's in lunge reach | 7% | 1% |

### The EP's two numbers, per player, of wave time

| | New | Old |
| :--- | ---: | ---: |
| The nearest own body (circling, winding, open or reeling) within 8 body heights | 56 to 57% | 79% |
| A lane free, and no circling own body within 8 body heights | 56 to 57% | 32% |
| An own body within 8 body heights, and no lane free | 11% | 42 to 43% |

**So it's neither "near, but the lanes rarely open" nor "trailing at 8 to 19".** The bodies in the fight are close. For about 4 in 10 of the moments when a lane is free, the player's bodies are not in the fight at all: felled and away, or still arriving. The players fell them just as fast with either pack (80 a minute), but each place now takes longer to come back.

## One lever at a time, on the new pack (Orb's state, 4 seeds)

| Lever | Blows landed a minute | Wind-ups a minute | Health lost | Own body within 8 bh | Free lane, nobody in range |
| :--- | ---: | ---: | ---: | ---: | ---: |
| None (the new pack) | 6.0 and 7.2 | 31 | 9 and 10% | 56 to 57% | 56 to 57% |
| **Refill as before:** after 2 ticks at 3.2 | **16.4 and 17.8** | **52** | **22 and 24%** | **77%** | **33 to 35%** |
| Lane gap: `twoPlayers.gapMul` 0.8 to 0.5 | 7.9 and 6.9 | 33 to 34 | 11 and 10% | 55 to 58% | 60 to 62% |
| Body speed as before: 0.8, 0.7, 1.0 | 7.0 and 6.6 | 34 | 10 and 9% | 57% | 55 to 56% |
| The old pack, all of it | 17.4 and 17.7 | 55 | 24% | 79% | 32% |

The refill alone gives back nearly all of it. The lane gap and the body speed give back nothing.

### The refill's wait alone, with the entrance kept at 2.0 (Orb's state, 4 seeds)

| `respawn.ticks` | Blows landed a minute | Wind-ups a minute | Health lost | Own body within 8 bh | Free lane, nobody in range | First 1.7 min, blows due on both |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 30 (the new pack) | 6.0 and 7.2 | 31 | 9 and 10% | 56 to 57% | 56 to 57% | 32 |
| 12 | 13.5 and 12.5 | 44 | 17% | 68% | 44 to 45% | 70 |
| 2 | 15.8 and 16.0 | 49 | 21% | 73 to 75% | 38% | 84 |
| 2, at 3.2 (the old refill) | 16.4 and 17.8 | 52 | 22 and 24% | 77% | 33 to 35% | 101 |
| The old pack | 17.4 and 17.7 | 55 | 24% | 79% | 32% | 106 |

## Two players who stand still (Camera's kind of scene, 4 seeds, 3 minutes)

The pack lands about as often with either pack, 86 to 92 blows a minute on the first player, so it isn't passive in itself. The difference only shows when the players fight back and fell bodies. On 2 of the 4 seeds the second player was never struck in either pack.

## Main's data (second, 4 seeds)

Main's data has neither `farFlatOut` nor the eased entrance on, and less pressure with either pack.

| Per player | New pack | Old pack |
| :--- | ---: | ---: |
| Blows landed a minute | 1.0 and 0.7 | 2.8 and 2.9 |
| Wind-ups a minute | 9 and 7 | 16.5 |
| Health lost | 1 to 2% | 5% |
| Run length | 8.0 min | 7.0 min |
| Own body within 8 bh | 20 to 32% | 34 to 43% |
| Free lane, nobody in range | 77 to 87% | 68 to 75% |
| No body in lunge reach | 52% | 37% |
| First 1.7 minutes, blows that came due on both | 3.8 (1 to 7) | 22.5 (12 to 31) |
