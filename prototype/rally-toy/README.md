# Rally Toy

Made with AI assistance (Claude). A prototype for the team; not for a public page.

This page has bright moving beams, fast movement and a small burst at each hit. If flashing or moving light bothers you, do not use it.

One page for finding out whether knocking an enemy back and forth with a partner is fun, before the game builds it. Open `index.html` by double-click in Chrome, Edge or Firefox, in a wide window. It loads nothing, keeps nothing and sends nothing.

It stays a file. It is never hosted and never linked from a public page (the clash toy's rule, Legal RL-468).

Built by Research on the EP's brief of 2026-12-21, on Game Design's rule in `docs/design/co-op-setups.md` sections 2 to 5. It is not the game's code. **What it found is in [FINDINGS.md](FINDINGS.md).**

## What you do

Two fighters, one flying body, a tower, the ground. You are on the left. The other side is the computer, or a second player on the same keyboard.

| | You | Player 2 |
| :--- | :--- | :--- |
| Fly, and aim | `W` `A` `S` `D` | the arrows |
| Hit | `F` | `I` |
| Beam (tap for a shot) | `G` | `O` |
| Tackle | `H` | `P` |

- **Launch:** when the body is still, hold Hit to wind up and let go. It goes up toward your partner.
- **Send it back:** press Hit once while it is in the air. You fly to where it is going to be.
- **Spike it:** hold down as you press Hit. **Lift it:** hold up.
- **Beam it:** hold Beam, let go. The beam goes where the body will be, then straight.
- **Tackle it:** you go on together. Hit throws it, down spikes it.
- `R` starts over.

The strip under the picture shows each hit, the speed the body left at, whether you met it head-on, across or from behind, and how long after the last hit it came.

## The switches

- **Who plays:** you and the computer, two players, or the computer on both sides to watch.
- **Two choices to feel.** These matter more than any slider.
  - Where a hit goes with no direction held: at your partner, or on along the way you flew in.
  - Whether you fly in the moment you press, or the press claims the body and you fly in when it is close.
- **The numbers of the one rule:** the speed a body keeps when met head-on, the share of your own speed that goes in, the top speed, the body's weight, how many hits and how long before it is spent, and the tower's strength. The far end of the last two sliders is "no limit".
- **Speed of the world:** full, three quarters or half.

## Three things to try

1. Watch the computer play both with "Sends it back". Read the speeds climb.
2. Play it yourself. Press Hit the moment the computer sends it, then let it come and press late. Feel which one is faster.
3. Tick "A press claims it" and do 2 again.

## What it leaves out

- Enemies that hit back, a crowd, damage, energy and the ground window after a landing.
- The pad. Keyboard only: the team's toys do not read the browser's list of devices. With eight directions and no thumb, a hit toward your partner goes at your partner.
- The tells (sound from the body's side, rumble, the edge pointer). You can see both players at all times, which the game's own cameras will not always give you.
- The game's camera. This one always holds both players and the body.

## Checking it, and the lab

- `node prototype/rally-toy/check.mjs` runs the page's own sums with no browser (the count is in its last line). It checks the page's text and colours, that one law and gravity are the only things that move the body, Game Design's own tables, the tower rule, replay from a seed, and the findings. `--page <file>` checks another copy.
- `node prototype/rally-toy/lab.mjs` prints every table behind FINDINGS.md, in under a minute. `node prototype/rally-toy/lab.mjs people` prints one: sliders, limits, grid, people, mash, weight, tower, spike, beam, team or chains. The same seeds give the same tables; the ones quoted are in `lab.txt`.

For pictures: `window.__rally.play(['rally', 'rally'], touches, ticks, seed)` plays two computer partners until that many touches and that many ticks more, and holds the picture.
