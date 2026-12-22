# Rally Toy

Made with AI assistance (Claude). A prototype for the team; not for a public page.

This page has bright moving beams, fast movement and a small burst at each hit. If flashing or moving light bothers you, do not use it.

One page for finding out whether knocking an enemy back and forth with a partner is fun, before the game builds it. Open `index.html` by double-click in Chrome, Edge or Firefox, in a wide window. It loads nothing, keeps nothing and sends nothing.

It stays a file. It is never hosted and never linked from a public page (the clash toy's rule, Legal RL-468).

Built by Research on the EP's brief of 2026-12-21, on Game Design's rule in `docs/design/co-op-setups.md` sections 2 to 5: the ninth cut, with the three things the tenth added, the eleventh's rule for whose the body is, and the charged return as the fourteenth has it. It is not the game's code. **What it found is in [FINDINGS.md](FINDINGS.md).**

## What you do

Two fighters, one flying body, a tower, the ground. You are on the left. The other side is the computer, or a second player on the same keyboard.

| | You | Player 2 |
| :--- | :--- | :--- |
| Fly | `W` `A` `S` `D` | the arrows |
| Hit | `F` | `I` |
| Charged hit (hold, let go) | `T` | `U` |
| Beam (tap for a shot) | `G` | `O` |
| Tackle | `H` | `P` |

Two people on one keyboard is cramped. The game itself uses pads.

- **Launch:** when the body is still, hold Hit to wind up and let go. It goes up toward your partner.
- **Send it back:** when your partner has sent it, press Hit once. It goes back at them, more than three times as hard as a plain hit. The sideways keys only fly you. After that it is your partner's until they touch it or it lies still, so pressing Hit again does nothing.
- **Send it back harder:** hold Charged hit while it comes, and let go once the ball at your fist has grown (a fifth of a second). It always goes toward your partner. Let go sooner and it is a medium. It rewards starting the hold in time, not the moment you let go. It stands in for the right stick held at your partner, and like Hit it does nothing to a body you have just sent them.
- **Spike it:** hold down as you press Hit. **Pop it up again:** hold up.
- **Beam it:** hold Beam, let go. The beam goes where the body will be, then straight.
- **Tackle it:** you go on together. Hit throws it with the speed you were carrying it at, down spikes it.
- `R`, or the button, is a new serve.

**The trail** is the colour of whoever sent it, and it grows with the speed: longer, wider, and one colour more at 1,400 and at 2,000. The strip under the picture shows each hit, the speed the body left at, and how long after the last hit it came.

## The switches

Three things are in view: start and serve, who plays, and the speed of the world. The rest is folded away.

- **Who plays:** you and the computer, two players, or the computer on both sides to watch.
- **Speed of the world:** full, three quarters or half.
- **How the computer plays:** its favourite move and how quick it is. It starts on "Sends it back".
- **The numbers of the one rule:** the speed a body keeps when it is turned back, what a hit on your partner's send counts, the top speed, the body's weight, how many hits and how long before it is spent, light, medium or heavy hits, and the tower's strength. The far end of the last two sliders is "no limit". "A press claims it" is here too: it makes you wait before you fly in, and the lab found it buys nothing.

## Three things to try

1. Play it: launch it, then press Hit once each time the computer sends it back. Watch the trail grow. The seventh hit slams it.
2. In the middle of a rally hold down as you press, or press `H` and then Hit.
3. Open "How the computer plays" and pick "Tackles" or "Beams".

## What it leaves out

- Enemies that hit back, a crowd, damage, energy and the ground window after a landing. So a charged hit costs nothing here, and letting go with nothing in reach does nothing. (The lab has blows from a pack; the page does not.)
- Striking your own pass up, down or away with the right stick, which the game's rule allows. Here a charged hit only goes toward your partner.
- The pad. Keyboard only: the team's toys do not read the browser's list of devices. One set of keys has to both fly and point.
- The tells (sound from the body's side, rumble, the edge pointer). You can see both players at all times, which the game's own cameras will not always give you.
- The game's camera. This one always holds both players and the body.

## Checking it, and the lab

- `node prototype/rally-toy/check.mjs` runs the page's own sums with no browser (the count is in its last line). It checks the page's text and colours, that one law and gravity are the only things that move the body, Game Design's own tables, that the page and the lab's ninth law agree tick for tick, the tower rule, replay from a seed, and the findings. `--page <file>` checks another copy.
- `node prototype/rally-toy/lab.mjs` prints the first law's tables behind FINDINGS.md, in under a minute; `--law 7` and `--law 9` the later laws' (`lab-7.txt`, `lab-9.txt`), and `lab.mjs page` the page's own rule, for people who time it and people who mash (`lab-page.txt`). `lab.mjs charged` prints the charged return's (`lab-charged.txt`). The first law lives in `first-law.js`; the page plays the ninth. `node prototype/rally-toy/lab.mjs people` prints one: sliders, limits, grid, people, mash, weight, tower, spike, beam, team or chains. The same seeds give the same tables; the ones quoted are in `lab.txt`.

For pictures: `window.__rally.play(['rally', 'rally'], touches, ticks, seed)` plays two computer partners until that many touches and that many ticks more, and holds the picture. `window.__rally.to(tick)` steps the held sitting on.
