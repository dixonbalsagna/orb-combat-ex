# Co-op passes: what the picture does (Camera, 2026-12-21)

For the EP and Game Design, on `docs/design/co-op-setups.md` §2 to §7 (read at the tenth cut, brought up to the twelfth). On paper: nothing is built. The numbers are geometry: two players held still a set distance apart in Orb's state, the design's arcs flown past the picture each of them really has.

## The short version

- **The frame already fits a rally at 12 to 20 body heights.** On one screen both players see the whole of it. On two PCs each player sees their own end.
- **Fast returns are the problem.** At the speed cap the body is on your screen for about a quarter of a second before it reaches you. A person needs about a third, though a press as it goes past still works. The whoosh and the pointer have to start the moment your partner hits it.
- **A body that lands outside both pictures moves nobody's picture.** It's a sound from that side.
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
| **You press, and it's in reach** | The picture leans toward the body, eased, no faster than the juggle's lean today. If the body starts outside, it also draws out to 20 body heights wide over about 0.4 s | It leans the same way, and never sizes itself to the body |
| **You press, and it's out of reach** | The press sends you at once (C5's rush). The picture stays on you and leads your flight, as a lunge does today | The pair's distance sizes it, as today |
| **You sent it, and your partner has it** | Nothing moves. Their pay-off can open the strip | Nothing: it's on the screen |
| **You didn't press** | Nothing moves, ever | The body never opens or closes the split |

The lean and the 0.4 s are first values. I'd build it with C3 and C4, from the juggle's own lean, so the body you pressed at is one more thing the picture leans to.

## A body that lands outside both pictures

- **With the pass arc that comes down in your partner's reach (C4), it takes a miss.** Nobody pressed, or they pressed late.
- **Nobody's picture goes after it, and the inset doesn't either.** Game Design settled this in the twelfth cut (§4): only broken bodies fly like that, so it's finished where it lands. You hear it land.
- That holds on two PCs and on one screen.

## What T41 needs before the rush (C5) is built

T41 is `horde_check`'s two-player test. Its pad never passes, so today it can't show any of this.

1. **A pad that passes:** B up and toward the partner, on a tap, at level 2 and at level 3, once an enemy is broken.
2. **A pad that answers,** on a third of a second's delay: X or Y back at the partner. And one that doesn't, for the misses.
3. **The distance between the players at each pass.** Nobody has measured it, and every number above depends on it.
4. **Rows for Camera,** on each PC and on one screen:

| Row | Line |
| :--- | :--- |
| Your picture's movement on the ticks your partner touches the body, when you haven't pressed | 0 beyond what your own fight causes |
| After you press at it: the hardest change in one tick | 0.010 of the width, an ordinary send's |
| The body on the receiver's screen, or its tell already playing, at least 20 ticks before the last press that still hits it (about 41 ticks after the partner's hit) | Every pass and return |
| The split opened or closed by a flying body | 0 |
| A player off their own picture | 0 ticks |
| Landings outside both pictures | Counted, no line |
| The picture following a body nobody met | 0 |

Encounter owns the pads, with C3 and C4. Camera adds the rows to its own reading and runs it twice: when those two land, and again before C5.

## Files

`docs/camera/runs/109827f65/co-op-passes/`: `pass_read.gd` (the reading) and `results.txt`.
