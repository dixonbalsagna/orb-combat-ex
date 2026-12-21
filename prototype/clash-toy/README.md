# Clash Toy

Made with AI assistance (Claude). A prototype for the team; not for a public page.

This page has bright moving beams and a burst at the end of each clash. If flashing or moving light bothers you, do not use it.

One page for feeling a single question: when two beams meet head-on, what should decide who wins? Open `index.html` by double-click in Chrome, Edge or Firefox. It loads nothing, keeps nothing and sends nothing.

It stays a file. It is never hosted and never linked from a public page (Legal, RL-468).

Built by Orb's stand-in on the EP's brief of 2026-12-21, for Game Design's question on the beam struggle (`docs/design/co-op-setups.md` section 6; the stand-in's review `docs/ep/reviews/co-op-setups-review-2026-12-21.md`). It is not the game's code and its numbers are first guesses.

## What you do

- **Start a clash:** the button, or `R`.
- **You are on the left.** Hold `Space` to keep your beam going. Tap `F` on the beat to shove.
- **Player 2** (pick it under "The other side") is on the right: hold `L`, tap `K`.
- **The beat** is the thud and the swell of the meeting point. Two beats play before anything moves. The strip at the bottom shows the next beats sliding to a notch; the notch is as wide as the tap you are allowed.

## The two ways

**A. How hard each beam pushes.** The meeting point slides all the time, toward the weaker side. A stronger beam pushes harder. Holding uses up energy, faster for a stronger beam; with none left the beam thins and pushes weakly. A tap on the beat doubles your push for a moment. It ends when the point reaches a fighter, when someone lets go, or when both are out of energy. Everything both beams poured in then goes off where the point stands, and the nearer fighter takes far more of it.

**B. Steps on the beat.** As the game has it now, by Game Design's description. The point moves once a beat: a little for holding, more for a tap on the beat. It ends when the point reaches a fighter (the whole beam comes through), or after sixteen beats: the side it ended nearer takes half a beam, and if it ended in the middle it goes off there and both take the same.

The two are tuned to be about as hard as each other against the computer, so what differs is the feel.

## Other switches

- **The other side:** the computer at three levels (it hits the beat 35, 60 or 85 times in a hundred), or a second player.
- **How strong each beam is:** 1 to 6 for each side.
- **Speed:** slows the world to six tenths while the beams are locked. Off to begin with. Added because Orb said on 2026-12-21 that slow motion might be considered for beam struggles.
- **Sound:** the beat, the shoves and the ending.

## What it leaves out

- **The stick's angle** (deflecting the other beam). Left out on the EP's word; it is easier shown later than asked.
- **A gamepad.** Keyboard only: the team's toys do not read the browser's list of devices.
- **Everything round the clash:** how it starts, the planet, the camera, a third fighter.

## Checking it

`node prototype/clash-toy/check.mjs` runs the page's own sums with no browser: 104 rows (the page loads and reads nothing and has no fades; no pure white anywhere, the lightest tones are cream; one burst a clash; the beat's swell changes size only; nothing changes the whole picture; the count-in; replay from a seed; each way's rules and endings; the computer's levels). `--page <file>` checks another copy.

For pictures: `window.__clash.play(way, ticks, share, foe, mine, theirs)` plays a scripted clash and holds the picture (`way` is `'push'` or `'steps'`, `share` is how often the left side hits the beat). The three stills in `stills/` were made with it.
