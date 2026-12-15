# A charge let go in a brawl goes after a rival who leaves

Encounter, 2026-12-13; gates finished 2026-12-15. **Ready for main:** both files apply on `04cfa6272`, and every gate passes ([runs.md](../../runs/35e32c60/charge-chase/runs.md)). Behind `grabCharge`: off on main, on in Orb's copy. Game Design's ruling: [rulings-2026-12-13.md](../../../design/rulings-2026-12-13.md), section 6, as corrected that evening.

**Before it reaches Orb's copy** (Game Design, rulings-2026-12-13.md, the slip ruling's section 3): it can land on main whenever it's gated, because `grabCharge` is off there. But Orb's copy turns `grabCharge` on, so QA reads it first, together with charge-causes, the hold that's always a charge, and the computer seeing every charge. Medium, 60 an arm, each at 55 or under.

    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/charge-chase/charge-chase.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/charge-chase/grant-tools.patch

They land together: the schema refuses the new number without Tools' patch.

## What you press and what happens

You hold B, or the right stick to stage 2 or more, in a brawl. You let go, and your rival leaves before it lands.

| They leave by | Before | Now |
| :--- | :--- | :--- |
| **Drifting apart** | Your blow vanished | It goes after them: up to 3 body heights, or 6 when full |
| **A flight strike** | Your blow vanished | It hits them while they wind up, and their strike never comes |
| **Dodging or boosting away** | Your blow vanished | It goes after them and misses. You're open for 0.33 s |
| **A burst** | Beaten | Beaten, and the game says by what |

- **The strength is what it was when you let go,** and it's already paid for.
- **After a rival who paid to leave,** by a dodge or a boost with the stick away, it reaches 3 body heights at either stage, and never 6. That's `brawl.chargeClose.leftBh` in `interrupts.json`, so QA can bring it to 2.5.
- **Past its reach** it meets nothing, and says `reach`.
- **A tapped B, or a stick let go before stage 2,** is as before. It isn't a charge yet.
- **Letting go on the very tick they leave counts too.**

## What beats it

**A dodge, for the 12 ticks any dodge protects,** whichever way they left: a dodge tap or a boost, with the stick away. That check is new. The blow asks as it arrives. It also covers a charge you were still holding when they left and let go soon after.

**A charge let go like this is never one of the game's planned exchanges.** Without that, a blow arriving on a rival who's running or dodging turned into one, and did nothing.

## How far off they are, measured

The rival leaves and keeps the stick away. The player stands still. In body heights past striking distance:

| Ticks since they left | A dodge tap | The boost alone | LT held, as a pad sends it |
| ---: | ---: | ---: | ---: |
| 4 | 0.9 | 0.9 | 2.5 |
| 8 | 1.8 | 1.8 | 6.1 |
| 12 | 2.5 | 2.6 | 10.1 |
| 16 | 3.2 | 3.3 | 14.1 |
| 20 | 3.7 | 3.8 | 18.1 |
| 30 | 4.8 | 5.2 | 28.2 |
| 40 | 5.7 | 6.5 | 38.2 |

- **Game Design was right about the pad.** A held LT sends the dodge, the boost and the dash together, and my first measurement left the dash out. With it, they're past 3 body heights in about 5 ticks and past 6 in 8. Nothing catches them, at 3 or at 6.
- **Which one the computer uses: a dodge and the boost together, without the dash.** In a brawl it only does that as its answer to a flight strike (`DirZip.aiReach`). It never pays to leave because it sees a charge. It walks out or leaves on a flight strike instead.

**So, after a dodge tap, with the player standing still:**

| Let go this long after they left | What happens |
| :--- | :--- |
| 1 to 10 ticks | Their dodge beats it |
| 11 to 13 | It lands |
| 14 or more | `reach` |

## Grant

**Tools** (`grant-tools.patch`): `leftBh` in the schema, a number from 0 to 12; three bad-data cases; and the `chargeClose` block they need in the sample data. `validate.js` and its self-test pass.
