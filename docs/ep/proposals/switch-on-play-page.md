# Play this: you keep your target (about 20 minutes)

*Draft by Orb's stand-in, 2026-12-09 (second cut, evening, with the EP's five answers), for the first build that has the kept target switched on. The EP fills in the build's place and date. The last section is for the EP and comes off before Orb reads it.*

**Where it is:** (the EP fills this in.)

## What's new, in one breath

You said: no surprise targets. In Pile-On you now **keep one target until you change it**. Your fighter faces them, the picture holds them, and when your target changes from one enemy to another you hear a low knock and feel a small tap in the controller. The one exception is your own knock-out, which has its own sound and rumble. Nothing is drawn on anybody.

You need a controller for the tap, and the sound on for the knock. One thing to try needs a second player.

## What to try

Play Pile-On for a few waves and try these, in any order. "Press" means Light; the others work the same way.

1. **Stay on one enemy.** Get between two enemies and keep pressing, with the stick let go. Every blow should go to the same one until they're down. Your fighter keeps facing them.
2. **Pull back mid-brawl.** While you're trading blows with someone, pull the stick away from them and keep pressing. You should stay on them. The left stick can't change your target while you're trading blows. To change mid-brawl, flick the right stick at someone else (the move guide calls that flick a Strike).
3. **Point, then press.** Step a little way out of the brawl. Push the left stick at another enemy further off and hold it a moment before you press. The picture should move to show them first. Then press: you go at them, they turn to square up to you, and you hear the knock and feel the tap.
4. **The enemy on you.** Fly a long way from your target and let a different enemy reach you. Press with the stick let go. You should hit the one on you, with a knock and a tap, because your target changed.
5. **A partner's knock-out** (two players). Both of you go at the same enemy. When your partner knocks them out, you should hear the knock and feel the tap, and your fighter turns to the next enemy. If you'd already pressed again, you shouldn't be flown off at someone far away.
6. **Nobody left near you.** Knock out everyone close. Your fighter should drop into a ready stance, fists up, facing the way it faced. It turns only when you press: a swing at the air turns it to the nearest enemy.
7. **The tap at three strengths.** In Settings there is a row, **Target tap: Off / Soft / Medium / Strong**. It starts on Medium. Soft is very faint, Medium is the one we built for, and Strong is about as strong as a light hit. Do numbers 3 and 4 again on each. Off is there for anyone who wants no tap at all, and player two has a row of their own.

## On purpose, not faults

- **No knock or tap when your own blow knocks your target out.** The knock-out's own sound and rumble already tell you.
- **No knock or tap when you had no target** and your press takes one. The swing itself shows it.
- **A keyboard has no tap.** The fighter's turn and the knock do the work.
- **If your target is very far off and nobody is near, a press swings at the air.** A tap never flies you across the map. Holding an attack to fly to a far target is planned and isn't in this build.
- **After a knock-out, if you'd already pressed again and nobody is within a step, your fighter settles** and doesn't swing at the air.

## Six questions

A word or a line each is plenty.

1. **Did a blow ever go to someone you didn't mean?** If yes: what were you pressing, and where was the stick?
2. **Before you press, can you tell who you'll hit?** Try it with two enemies on the same side of you.
3. **The tap: which of Soft, Medium and Strong would you keep?** Is it always smaller than a hit?
4. **The knock: did you notice it?** Did it ever get in the way of a hit's sound?
5. **The picture: when you point at a far enemy, do you see them before you press?** Did the picture ever move when you didn't want it to, push your own fighter to the edge, or sit too far out so the fighters looked small?
6. **Number 6 and the settling after a knock-out: right, or does it feel like the game ate a press?**

## If something looks wrong

Say what you pressed and what you saw, and roughly when in the run. If the same thing happens twice, that is the most useful thing you can tell us.

## For the EP (take this section off before Orb reads it)

- **Switches this page assumes are on:** the kept target (`target.enabled`), the tap (`hapticTarget`), and Camera's target frame (`hordeTargetFrame`; the EP's word of 2026-12-10: on in this build, now that the fix for a target high above the player has landed as 5380dc4e1). Animation's body turn and Audio's knock follow the kept target.
- **Number 7 matches the row on main** (UI 0c86bc557, Controls 93ec8dcec, the hookup 0bc4a1735): "Target tap", one row for each player, Off / Soft / Medium / Strong, starting on Medium. Soft is 0.15 for 22 ms, Medium 0.2 for 30 ms, Strong 0.3 for 30 ms (`data/input/timing.json`, `haptics.targetTap`). I read the words in `ui/data/options.json` and `ui/data/settings.json`; I haven't seen the screen.
- **The row's help line is being reworded** (the EP, 2026-12-10; UI's park w12-tap-help, Legal reading it): "Your controller may give a short tap when your target changes to another enemy. Off turns it off." The old line said "an enemy you did not pick", but the tap also comes when you point from one enemy to another, as number 3 has Orb feel. The page's opening paragraph now says the same as the new help line.
- **The knock stays at one level** (the EP's answer). Question 4 asks only whether it is noticed and whether it gets in a hit's way.
- **Button names, checked against main's move guide** (`ui/data/howto.json`, `ui/data/hints.json`): "Light" is the guide's own word. The right stick's flick is "Strike" in the guide, so number 2 now names it. Nothing else on the page names a button.
- **Shots are left out on purpose** (the EP's answer: they stay out). The refused shot's sound is in Audio's co-op set, which is off in the build, so a refused shot would be silent.
- **Camera's short wait.** Cut 2 added a 10-tick wait before a pointed enemy pulls the picture. Number 3 says "hold it a moment" for that reason, and question 5 is how we find out whether the wait costs the look-before-you-press.
- **The feel page's own question** (settle or swing after a knock-out) is question 6 here, with "settle" built.
- **Number 5 needs a second player** on the same PC or over the network. Alone, Orb skips it.
