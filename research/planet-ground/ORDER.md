# Does it matter which blow came first?

Research, 2026-12-21. For Simulation, World and Netcode. Run it again with `node research/planet-ground/order.mjs`.

**Short answer.** No, as long as the ground is worked out from the whole list of blows and never changed blow by blow. Then the same blows give the same ground in any order. It stops being true the moment one blow's size, depth or path is read from ground that another blow has already changed.

## The rule in one line

`ground(place) = break( healthy ground(place), total cut(place) )`

- **Total cut** is the sum of what each blow digs at that place. Each blow's share depends only on its own record and the place.
- **break** is a kind's rule (blocks, plates, slices). It reads only the healthy ground and the total, never the ground as it stands now.

## Tested

The same five blows (slams, a skid, a trench, a beam, overlapping) in all 120 orders, 12 sets, 1,440 places. The two whole rules ran in every seventh order.

| How the blows are added up | Places where the order changed the ground | Worst |
| :--- | ---: | ---: |
| Every blow adds its depth | none | 0 |
| The same, with a limit on the **total** | none | 0 |
| Bowls add; trenches and beams count only their deepest | none | 0 |
| Each blow digs less the deeper the place already is, as a share of what is left | none | 0 |
| Raised edges by the lab's rule | none | 0 |
| Layered rock, the whole rule | none | 0 |
| Thawed soil over rock, the whole rule | none | 0 |
| A trench cuts **to** its depth and a bowl adds, as they land | 28% | 91 units |
| The last blow at a place decides | 53% | 104 units |
| Each blow is made smaller by the hole already at its middle | 76% | 63 units |
| A fresh blow raises an edge, one inside an old hole raises none, as they land | 86% | 89 units |

"None" means within a ten-million-millionth of a unit. **It is not bit for bit:** adding the same decimals in another order changed the last digit at up to 22% of places. See "Exactly the same" below.

## When it holds

1. **Each blow's record holds finished numbers:** place, direction, length, width, depth, kind of touch.
2. **Shares are never negative,** and they are added up, or the deepest one is taken.
3. **Limits act on the total,** not on one blow at a time.
4. **Mixed forms are grouped by form, not by arrival.** Add up all the bowls, take the deepest of all the trenches, then add the two.
5. **The kind's rule only asks** "how much is cut here?" or "how much is cut at this block's middle?"

**Old craters as the new base** comes free: a second blow adds to the total, so it digs from the old floor.

**Blows in one tick** are the same case as any others. Nothing has to decide who goes first.

## When it does not hold

| Case | Why | What to do |
| :--- | :--- | :--- |
| A blow's depth or size is read from the ground when it lands (a shaft limit, a repeat blow growing the old hole) | The second blow sees the first | Put the limit on the total. Otherwise the order is part of the answer, and the record must keep the result |
| Where a body lands, how it skids or bounces, what a beam hits | It moves over ground as it is, so order matters there, and should | The fight works it out once and writes the finished trench on the record. After that the ground is free of order again |
| Two bodies skidding in one tick | Each reads the ground | Both read the ground as it was at the start of the tick |
| Raised edges, if "was this ground fresh?" is asked at landing | The first blow raises an edge and the second doesn't | The lab's rule below |
| Loose slabs moved by sweeping over neighbours until they settle | Each sweep starts from the last result | Give the settled shape by a formula, as the lab's sand, soil and mud do |
| A hillside letting go, a river changing course | They read the slope and the water as they are | One record each, written once |
| Joining old records into one to save room | The joined shape is not the sum of the parts | Join in a fixed way at a fixed count, and treat it as an event of its own |
| Things that are not height: the topmost loose slab, a burn's colour, who did it | "Nearest" or "latest" can tie | Break ties by record number |

## Raised edges without asking who came first

At a place, each blow offers a raised edge. It is multiplied, for every **other** blow, by a number that is 0 inside that blow's lip and climbs to 1 a little way outside it. The highest offer wins.

- Nothing is raised inside any crater, older or newer.
- A crater dug into an older one's edge takes that part of the edge away.
- **It differs from the plan's words in one case.** If a big blow later swallows a small one, the plan would have the big one raise a full edge right through the small hole. Here the edge is missing where the small hole's lip was. It looks right, because the small hole is still there.

## Exactly the same on every PC

- **Add in record order.** Every PC holds the same list, so the last digits agree. This costs nothing.
- **Or store whole numbers.** Rounding each share to 1/256 of a unit made every order agree bit for bit.
- A block that goes "when the cut passes its middle" could flip on a last digit. It didn't once in these tests, but adding in record order removes the chance.
- The graphics chip works in shorter numbers, so its picture may disagree with the fight by a hair at a block's edge. The fight should stand on its own answer.

## What this could simplify in the game

Read from `sim/world/store.gd` and `sim/world/crater.gd`. **Simulation and World should check my reading.**

- **Already true:** the planet store adds up craters and takes the deepest trench. Reading it doesn't depend on order, apart from last digits.
- **Not yet:** a crater's size is settled when it lands, from the ground around it (the shaft limit, a repeat blow replacing an older record). On the older strip, heaps are settled by sweeps.
- If the limit moves to the total, a repeat blow is just one more record, and nothing has to replace anything.
- The store's running checksum depends on order even where the ground doesn't. If two PCs ever receive records in different orders, sort by record number first.
- Any tile of ground can be rebuilt from the records that touch it, in any order, on any thread.
- **The price:** every record that touches a place is read each time. The total has to be kept per tile once a place has more than a handful.
