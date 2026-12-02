# A warning when a beam is coming at you: three to pick from

UI & UX, 2026-12-02, for Orb. Paper and mock pictures only: nothing in the game changes until you pick.

**Why:** with captions off, nothing on screen warns you that a beam is coming. The friends' sheet says so. Captions, when on, name a beam charging and firing.

**All three:**
- only the player being shot at gets the warning (never the computer);
- it starts when the other fighter starts gathering, changes when the beam leaves their hand, and goes when it arrives or you answer it;
- nothing is drawn over a fighter, nothing flashes, pulses or blurs;
- the words are ones the game already has;
- they can be switched off in Settings.

The mock pictures show grey blocks where the fighters would be. They are in `docs/ui/img/run/h7-beam-warning/` (`a.png`, `b.png`, `c.png`).

## A. A line at the screen's edge, with a countdown (already built, switched off)

![A](img/run/h7-beam-warning/a.png)

- **You see:** a thin line at the edge of the screen on the shooter's side, with a small arrow. Beside it, a box: BEAM CHARGING, then BEAM INCOMING with your own FIRE BACK and DODGE buttons and a bar that runs down. DODGE stays dim until dodging would work (about the last quarter second).
- **Split screen:** it should sit at the edge of your own half. **As built it does not:** it uses the whole screen's edge, so the left player's line could land in the right player's half. A small fix, needed first (found by reading the code, not by playing).
- **Reduced flashing (on by default):** the line is never thicker than medium. It never blinks, and is never white, gold or red.
- **One thing against your rule:** the line comes in and goes out over a tenth of a second instead of snapping on. Legal asked for that.
- **Good:** the corner of your eye catches the edge while you watch the fight, and it says which side. **Bad:** the box sits near the fight (it is held back whenever it would touch a fighter).
- **Work:** small. The split-screen fix, new starting settings, then switch it on.

**The starting settings matter.** As built, a new player gets only the line, and only when the shooter is off screen, so in most of a match they would see nothing. I would start everyone with: line always, box on, warning from the first moment of the charge.

## B. A warning under your own panel

![B](img/run/h7-beam-warning/b.png)

- **You see:** a strip under your health-and-charge panel in your corner. Striped with BEAM CHARGING and an arrow toward the shooter; then BEAM INCOMING with your buttons and the running bar.
- **The charging bar does not fill:** the game does not tell the screen how long a gathering will last. A filling bar would need that added first.
- **Split screen:** nothing changes; your panel is already yours.
- **Reduced flashing:** nothing to limit. It appears and disappears at once. With Reduced motion on, the bar drops in four steps.
- **Good:** never near the fight, no rule bent, works in split screen as it is. **Bad:** you have to look at the corner, in the second when you are watching the beam. Easy to miss.
- **Work:** medium. A new strip, fitted at every screen size.

## C. The rival's panel says it

![C](img/run/h7-beam-warning/c.png)

- **You see:** a label under the shooter's panel: outlined BEAM CHARGING, then a solid BEAM INCOMING in their colour. No buttons, no countdown.
- **Split screen:** it sits on their panel, which is over the other half of the screen: the wrong place for you to look.
- **Reduced flashing:** nothing to limit. One change from outline to solid.
- **Good:** the smallest, and it says who is charging. **Bad:** the easiest to miss, and it does not help you answer.
- **Work:** small.

## My recommendation: A

It is built and tested, it is the one you can notice without looking away from the fight, and it teaches the answer. B is the one to take if the box near the fight, or the line's tenth-of-a-second arrival, bothers you.

## What I need from you

1. **A, B or C?** (Or none: captions stay the only warning.)
2. **If A:** is a line that comes in over a tenth of a second all right under your no-fades rule?
3. **On for every new player, with a switch to turn it off?** I would say yes.

*For the team:* the events are `beam_charge` and `beam_window` (`sim/director/beamplay.gd`); which kinds of beam send them should be re-checked at switch-on. The built design and its settings: `beam-answer-alert.md`. B and C would need Legal's look before building.
