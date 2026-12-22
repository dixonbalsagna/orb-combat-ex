# Co-op passes: what the picture does (Camera, 2026-12-21)

For the EP and Game Design, on `docs/design/co-op-setups.md` §2 to §7 (the tenth cut). On paper: nothing is built. The numbers are geometry: two players held still a set distance apart in Orb's state, the design's arcs flown past the picture each of them really has.

## The short version

- **The frame already fits a rally at 12 to 20 body heights.** On one screen both players see the whole of it. On two PCs each player sees their own end.
- **Fast returns are the problem.** At the speed cap the body is on your screen for about a quarter of a second before it reaches you. A person needs about a third. The whoosh and the pointer have to start the moment your partner hits it.
- **A body that lands outside both pictures moves nobody's picture.** The last one to touch it gets the strip, and only when the landing is worth seeing.
- **The ceiling needs no number from me.** Level 3's top is 6.3 body heights, and there are 5.6 to 7 over your head, so it leaves the top of the screen for a moment and comes back.

## What each picture shows

On your own PC the picture is about 15 body heights wide and 8 high, or 18 by 10 when the pack stands wider. On one shared screen it's 20 by 11 at 8 to 12 body heights apart, and 24 by 13 at 16. By 24 apart it has split.

**How long the body is on the receiver's own screen before it arrives:**

| | 12 apart | 16 apart | 24 apart |
| :--- | ---: | ---: | ---: |
| Level 2 pass | 1.6 s | 0.9 s | doesn't reach |
| Return at 963 (the first step's speed) | 0.8 s | 0.7 s | 0.5 s, and it falls short |
| Return at 1,387 (a first medium) | 0.6 s | 0.45 s | 0.45 s |
| **Return at the cap, 2,500** | **0.33 s** | **0.25 s** | **0.24 s** |

At 16 apart it drops under a third of a second from about 1,800, which a rally of mediums reaches on its second or third return.

(I left out 20 apart: the two stood on different ground there, which spoils the receiver's reading.)

**How long it's on neither PC's screen:** at 16 apart, 0.15 s of a level 2 pass and 0.1 s or less of a return. At 24 apart, 0.3 to 1 s of a return. A return that nobody meets flies on about 37 body heights and spends 0.7 to 1.5 s of its 2.3 out of both.

## What the frame does

| Moment | Your own PC | One shared screen |
| :--- | :--- | :--- |
| **Your partner passes** | Nothing moves. The pointer and the whoosh tell you | Nothing moves. Both players and the body are in it up to the split |
| **You press to claim it** | The picture leans toward the body, eased, no faster than the juggle's lean today. If the body starts outside, it also draws out to 20 body heights wide over about 0.4 s | It leans the same way, and never sizes itself to the body |
| **You rush to it** | It stays on you and leads your flight, as a lunge does today | The pair's distance sizes it, as today |
| **You sent it, and your partner has it** | Nothing moves. Their pay-off can open the strip | Nothing: it's on the screen |
| **You didn't press** | Nothing moves, ever | The body never opens or closes the split |

The lean and the 0.4 s are first values. I'd build it with C3 and C4, from the juggle's own lean, so a claimed body is one more thing the picture leans to.

## A body that lands outside both pictures

- **With the pass arc that comes down in your partner's reach (C4), it takes a miss.** Nobody pressed, or they pressed late.
- **On two PCs, the last one to touch it sees it land, in the strip,** as Game Design asked. It needs something to see: through a building, into its face, or a level-3 crater. It scores 2 as a show-off and keeps every wait the strip has.
- **Any other miss is a sound from that side.** A strip for a body falling in an empty field teaches players to ignore the strip.
- **On one screen there's no strip,** so it's the sound and the crater.
- **For Game Design:** a missed return can fly on for over a second with neither player seeing it. If it lands with nobody near, does the enemy get up there, 37 body heights off, or come back to the fight? Camera would rather it came back.

## What T41 needs before the rush (C5) is built

T41 is `horde_check`'s two-player test. Its pad never passes, so today it can't show any of this.

1. **A pad that passes:** B up and toward the partner, on a tap, at level 2 and at level 3, once an enemy is broken.
2. **A pad that answers,** on a third of a second's delay: X or Y back at the partner. And one that doesn't, for the misses.
3. **The distance between the players at each pass.** Nobody has measured it, and every number above depends on it.
4. **Rows for Camera,** on each PC and on one screen:

| Row | Line |
| :--- | :--- |
| Your picture's movement on the ticks your partner touches the body, when you haven't pressed | 0 beyond what your own fight causes |
| After you claim it: the hardest change in one tick | 0.010 of the width, an ordinary send's |
| The body on the receiver's screen, or its tell already playing, at least 20 ticks before it arrives | Every pass and return |
| The split opened or closed by a flying body | 0 |
| A player off their own picture | 0 ticks |
| Landings outside both pictures | Counted, no line yet |

Encounter owns the pads, with C3 and C4. Camera adds the rows to its own reading and runs it twice: when those two land, and again before C5.

## Files

`docs/camera/runs/109827f65/co-op-passes/`: `pass_read.gd` (the reading) and `results.txt`.
