# The throw's first go, from the menu (22 December 2026)

Tree: branch `proof/throw` at `a5af24179` (the crater cure), with Orb's switches on. No slabs, sound or new camera in it, so only the body and the trench are judged.

## How it was run

Case `throwpad` of `docs/qa/pending/copy-smoke/q_probe.gd` (`--q-sub=matrix`, `net`, `net:duel`), headless, with simulated pad presses. Each start is a two-player match from the menu on the named planet, the entrance played once and skipped once, then one throw right and one left with the match put back between them. Nothing in the match is changed; the planet is the only thing set.

A throw is **good** when it is thrown along the ground, rises no more than 5 body heights (bh), never stops from over 900, and digs a trench at least a third of its length. The one-third bar is QA's own.

## Menu starts

Played and skipped gave the same result on every throw. Numbers are bh: along / highest / trench.

| Planet | Right | Left |
| --- | --- | --- |
| 1 | 22.8 / 0.0 / 9.5 | 19.3 / 0.5 / 8.3 |
| 2 | 12.1 / 0.1 / 3.9, **short trench** | 11.5 / 0.5 / 3.9 |
| 3 | 13.1 / 0.0 / 6.3 | 14.2 / 0.5 / 6.6 |
| 4 | 20.6 / 0.0 / 8.4 | 21.1 / 0.5 / 8.8 |
| 5 | 10.0 / 0.0 / 3.8 | 10.6 / 0.5 / 4.4 |
| 6 | 10.0 / 0.8 / 2.9, **short trench** | 10.8 / 1.5 / none, **sent across** |
| 7 | 12.5 / 0.0 / 5.8 | 14.3 / 0.5 / 6.8 |
| 8 | 13.4 / 3.2 / 2.6, **sent across** | 15.7 / 1.9 / 3.8, **sent across** |
| 9 | 10.9 / 0.1 / 4.9 | 10.9 / 0.5 / 5.2 |
| 10 | 18.7 / 0.0 / 7.8 | 21.6 / 0.5 / 9.0 |
| 11 | 14.7 / 0.0 / 6.4 | 13.2 / 0.6 / 6.2 |
| 12 | 20.0 / 0.0 / 8.3 | 20.3 / 0.5 / 8.5 |

**19 of 24 good**, with the entrance played and again with it skipped.

- **Three are a real miss: planet 6 left, planet 8 both ways.** On planets 6 and 8 the rival starts the match 1.1 and 1.3 bh above the ground (not over sea, not flying by any state; the thrower is on the ground). The throw counts a rival within 1 bh as on the ground (`stick.json` `groundThrow.upBh`), so he is sent across. Planet 6 to the right passes under the line (0.8 bh at the let-go) and is thrown.
- A second run of planets 2, 6 and 8 gave the same verdicts and the same thrown rows; the figures of the throws sent across differ (each new match has its own seed): 6 left 4.4 / 3.2 / none, 8 left 10.6 / 3.3 / 0.6.
- **Two are only QA's bar:** planet 2 right and planet 6 right are thrown along and stay low, with a trench just under a third of the length.
- Planet 7 to the right, which flew to 8.7 bh with no trench on the tree before, is mended.
- No body stopped in one tick from over 900, and there were no script errors.

## Network starts (pretend link)

Built by the game's own Host path (`lan_match`, `lan_start`) over a link with both ends inside the program; no socket.

- **As the menu makes it:** the match is a Pile-On and the throw along the ground is off in a Pile-On, so there is nothing to try.
- **Stand-in the menu cannot reach** (same link, Pile-On left off; planet 7): 4 of 4 good, host and joined player, right and left (12.6 to 13.7 along, at most 0.8 high, trench 5.2 to 6.3). Both ends had every fighter in the same place and the same trenches. These rows are the proof to run again if the host gets a pick of mode.

## Not covered

One throw each way at the match's first tier, against a rival who does nothing. A real controller and a real second PC were not used.
