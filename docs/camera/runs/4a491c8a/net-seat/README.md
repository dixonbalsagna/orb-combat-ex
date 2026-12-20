# net-seat: in a network match, the picture is this PC's player's alone, never a split (Camera, 2026-12-20)

Orb's LAN notes (docs/ep/reviews/orb-lan-playtest-2026-12-20.md): over LAN or online, each screen shows its own player's picture; the partner pointers and the map guide; split screen is for two players on one screen. Game Design's rulings-2026-12-20 §8 says the same.

## What the code did (the EP's question)

- `main.lan_start` set `split_rig.test_human_slot` to this PC's seat. But the rig reads that only through `_solo_follow` (follow the human alone instead of splitting), and that runs only with `solo_split` false. Its default is true ("split like two players").
- In a network duel, the screen split when the fighters parted, the far player in a pane of their own.
- In a network Pile-On, both seats counted as in the match. Pile-calm's two-player view (`_poc_two`) framed the remote partner in its keep box, and its split (calm-panes) opened for them.

## The fix

`net-seat.patch` (Camera's), `render/camera/split_rig.gd`:
- `net_seat` (-1 off): this PC's seat in a network match.
- In a Pile-On, `_roster` treats the other seat as away. Its slot is stood in for by this PC's seat, so the rig sees one player alone: the one-player calm picture, one view, never a split (the code path a solo Pile-On already takes).
- In a duel, `_solo_follow` is on with a network seat. When the split would open, this PC's pane has the screen from its first tick (`e` = 1), so no second pane is ever drawn. The opening's blend takes the picture from the shared view to this player's.
- The launch hold (`_begin_solo("hold", …)`: stay with the player who wasn't launched) never holds on the other PC's player (Netcode's note). With this PC's player launched, the follow above keeps the picture on them.

`grant-rendering-main.patch` (Rendering's `render/core/main.gd`, two lines): `lan_start` sets `split_rig.net_seat = slot`; `lan_end` sets it back to -1. Online goes through the same `lan_link` (`game.lan_start`), so LAN and online both get it.

`render/camera/tests/net_seat_read.gd` (new): the reading below. It isn't a CI check.

Both patches are against 3158e9835 and apply to today's HEAD. With `net_seat` at -1 (every local match), every line runs as before.

## The read (net_seat_read.gd, Reduce flashing on, 1500 ticks)

| Scene | Two panes shown (no seat / seat 0 / seat 1) | This PC's player off the picture |
| :--- | :--- | :--- |
| Pile-On, the scatter pads, seed 3 | 1229 / 0 / 0 | 0 / 5 / 0 |
| Pile-On, the scatter pads, seed 5 | 1333 / 0 / 0 | 11 / 0 / 0 |
| Duel pulled 60 body heights apart, seeds 3 and 5 | 891 / 0 / 0 | 58 / 58 / 0 |

- The Pile-On's 5 ticks (seed 3, seat 0, ticks 106 to 110) come in the one view, as the pad breaks away at about 7,000 units a second: the one-player calm picture's own keep, as for a player alone.
- The duel's 58 ticks are the same with no seat (the scripted pull-apart outruns the one view before any split rule acts), so they aren't this change's.

## Not in this park

- §9.7's rings in a network match part and rejoin by the partners' distance (the ruling). That's with the ring work.
- The partner inset (§8) is planned separately.

## Records

See `results.txt`.
