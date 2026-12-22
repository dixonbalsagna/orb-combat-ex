# The rematch: the holes stay

Game Design, 22 December 2026, on the Executive Producer's ask. **For use if Orb says yes** to "when you press rematch, do the holes stay?" Nothing is built. It replaces the Versus and Pile-On rows of [ground-that-breaks.md](ground-that-breaks.md) §4. The limits are from [broken-ground-contract.md](../architecture/broken-ground-contract.md). 1 bh is a body height. Numbers are *first values*.

**Rematch is the same ground, wrecked as you left it. New match is a fresh place, whole.** Two buttons, no setting.

## 1. The smallest version that feels good

You press Rematch. There's no intro. You're standing at the edge of last time's damage, with the biggest hole of the last fight just behind one of you and the town's gaps on the skyline. The dust has settled, the fires are out, the lava is dark and the burn marks are gone. Nothing on screen explains it. Then you hit someone into the old hole.

| | In a rematch |
| :--- | :--- |
| **Craters, trenches, a beam's cut** | **Stay,** same place, same shape, fully open from the first tick |
| **Fallen buildings** | **Stay fallen.** Never a quiet rebuild |
| **Damaged buildings** | Stand whole again *(later: keep their damage)* |
| **Burns, cracks, fires, dust, loose pieces** | Gone. By an old count they're most of the records, and the holes tell the story without them |
| **Trees** | Back, except where the ground is cut |
| **Water** | Settled at the level its hole already has |
| **People** | Back in whatever still stands, and free to get clear as always |

**The same for a duel and for Pile-On.** Pile-On's first wave comes from the houses while one is in reach, and from in front when none is, as already ruled.

**How many matches:** as long as you keep pressing Rematch. New match, or going back to the title, ends it.

## 2. Where you start: the edge of the damage

"Rematch stays where you are" means the same place, not the same spot. **Along the line the last match opened on, take the nearest spot, at most 150 bh away, where:**
1. **both fighters stand on whole ground:** at most 10% of the 15 bh round each is rough (§4's old promise for old battlefields), and [where-a-fight-starts.md](where-a-fight-starts.md) §1's fair rules hold;
2. **it's the same kind of ground,** so a picked range is still a range;
3. **an old hole at least 1.5 bh deep lies 3 to 10 bh behind one fighter,** so it's in the opening picture. If no spot has one, drop this rule;
4. **in Pile-On, a standing house is in reach,** if any spot has one.

If nothing passes, take the least broken fair spot.

**This is what keeps it fair and fresh.** Nobody starts in yesterday's hole. There's whole ground on one side to break and old ground on the other to be thrown into, and the start creeps along as you wreck the place. **The hole's side alternates** each rematch, so neither player keeps it at their back.

A wrecked place still answers: a hit on old ground digs less deep, unless it's bigger than what broke it, and no spot passes the depth limits.

## 3. The store's cap

**Between matches the list may be rewritten, once, by one rule. During a match nothing is ever removed.**
- **Carry at most 4,096 records,** a quarter of the store, so a new match always has 12,288 left.
- **Each skid's pieces are joined first.** Today one skid tick can write two records, so a few long trenches would fill the quarter by themselves.
- **Over the limit, the shallowest holes close first,** and a trench stays or goes whole.
- **If a match still fills the store,** the contract's rule holds: the blow hurts and sounds, and leaves no hole.

## 4. New match, and the campaign

- **New match moves on:** a new place, whole, even on the same planet. *Later:* the planet could keep its damage for the sitting, so you might fly past your old battlefield.
- **The campaign keeps it for the whole story,** as Orb answered: a flattened city "stays flattened the next time that planet comes up". It saves the same list with the story. Grass may creep in and a hole by water may fill, but the shape stays. A town is rebuilt only when the story says so. A new story starts whole.
- **Another age of the same spot** (an ice age) starts whole. It's a different planet.

## 5. Who builds what

| | The smallest version |
| :--- | :--- |
| **Simulation** | A match can start with an old list. The first N records are old: fully open, never "just opened". **One trap:** cracks and pieces are drawn from the match's seed, so with a new seed an old hole would rearrange itself. Old records need the seed they were made with. A replay of a rematch holds the list it began with |
| **World** | Joins the skids and applies the limit. A beam's cut is stored with its burn, so keep the cut and drop the burn. Finds §2's spot. Lays the fallen buildings: a match can already start with a worn town (`applyWear`), but by share, so it needs the exact buildings |
| **Netcode** | Both PCs already hold the same list. Compare one number before the start. If it differs, both start whole and the match goes on |
| **UI** | Nothing new on screen. Rematch and New match exist |
| **Performance** | The cost of 4,096 old records. A LAN snapshot copies the whole list today, half to three quarters of a megabyte more, so the contract's count-and-hash snapshot should land first |

**Can wait:** building damage short of falling, burns, the campaign's save, damage that lasts across New match.

## 6. QA's rows

| # | Row | Pass |
| ---: | :--- | :--- |
| 1 | Ground heights at fixed points, end of one match against the start of the next | Identical, except for holes the limit closed |
| 2 | Rough ground in the 15 bh round each fighter at the start | 10% or less |
| 3 | An old hole in the opening picture, when the last match left one 1.5 bh deep | 80% or more |
| 4 | Win rate of the fighter with the old hole behind them, 300 mirror matches | 45 to 55% |
| 5 | New holes over 1 bh deep, fifth match in a row against the first | At least 80% as many |
| 6 | Five rematches in a row: records carried; load time; tick cost | 4,096 or fewer; no more than 1 s longer; inside Performance's budget |
| 7 | LAN: the ground's number on both PCs at the start of a rematch | Equal every time |
| 8 | A replay of a rematch | Matches to the end |

**How sure this is:** nobody has counted how many records a match leaves with today's trenches. The 4,096 rests on that, so QA counts it first. If Orb says no, Rematch keeps the place and starts it whole, and only §2's spot rule 2 is left.
