# The pull into a close fight: how the genre sizes it

Research & Prototyping, 2026-12-01, for A3 (next-jobs Research 2). It sets Game Design's numbers (`docs/design/gravity-well-reading.md`) beside published practice: studios' patch notes, publisher feature pages, player guides and two peer-reviewed studies of aim assistance. No game names here. The sources are listed in Research's report to the EP. A body height (bh) is about 75 units, and I take a person in a grounded game as about 1.8 m.

**In short:** our three distances are the flying genre's three. Prior art backs Game Design's two big rules: the pull acts on the player who pressed, and there's a free but exposed way out beside a paid clean one. It raises two questions Game Design hasn't ruled: does the snap follow a defender who moves, and should a press facing away still snap?

## 1. Three bands of range

The flying-brawler genre's guides describe **close, middle and long range.** Up close, a press is a blow. In the middle, the press turns into a short automatic dash in. From long range there's a dedicated homing dash or rush. Once started it's a fixed action, it's beaten by a sidestep or a timed vanish, and in some games it costs energy.

| Band | The genre | Ours |
| :--- | :--- | :--- |
| Close | A press is a blow | The brawl, within 4.5 bh |
| Middle | A press dashes in on its own | The well: a press snaps in, 12.5 bh at base, up to 20 |
| Long | A committed, readable chase, sometimes paid | LT flat out, or flat out + B, the long strike |

**The fit is good.** Game Design's edge band, 3 bh past the well with a pulse and a sound, matches a pattern in shooters' aim assistance: a larger zone that notices a target and a smaller one that acts.

## 2. How far: grounded games print numbers

Live games with melee lunges publish their reach in patch notes:

- **A team shooter:** a lunge up to about **3 m**, raised in a melee rework to about **4.5 m** on average and varying by weapon. It came with a sight that lights up when a lunge is possible, and quick melee was later made "slightly more generous".
- **A melee action game:** a slipping lunge cut from **5.75 m to 4.75 m**.
- **A military shooter:** melee lunge distance cut by **30%** to match its predecessor.
- **An extraction shooter:** knife lunge cut by about **10%** and its **targeting angle by about 20%**.

**That's 1.7 to 3.2 bh.** Our well, at 12.5 bh, is four to seven times that, and up to twelve times at its 20 bh cap. That's expected, since the flying genre's middle band is a dash, not a lunge. **But no publisher prints that band's distance or speed,** so 12.5 bh can't be checked against a number.

**The direction is clear:**

- Of the five changes found, four cut reach or angle because melee felt too strong.
- The one rise came with a cue that shows when the lunge will fire.

So start at Game Design's 12.5 bh, and grow it only once the edge cue is in (call 1's pulse and sound). A cue on the sight isn't open to us, since markers over fighters are rejected.

Sizing by weapon has precedent, so ours by heft does too. **Growing the reach with power is ours alone,** as far as I found.

## 3. Who gets moved: the aim-assistance studies

Aim assistance comes in four kinds:

- **gravity**, which pulls your cursor toward the target;
- **stickiness**, which slows it over the target;
- **a larger hit area;**
- **magnetism**, which bends the shot toward the target and leaves your aim alone.

What the studies found:

- **In 3D shooters** (Vicencio-Moreira et al., CHI 2014), magnetism and the larger area worked across situations, while gravity and stickiness, the two that move or slow the player's own control, did poorly. A later review sums up the first two as narrowing skill gaps without being much noticed.
- **In a 2D study** (Bateman et al., CHI 2011), gravity did narrow score gaps. Weaker players had more fun and still thought it fair once told.

**For us:**

- **The snap is magnetism.** It acts only on a press, which is the kind prior art finds both effective and unseen.
- **The draw is gravity.** It moves a body its player didn't steer.
- **S2's ruling 2** (the draw only in silence) is the step prior art supports. It also hints that the draw does little of the work: Game Design already calls it "gentle on purpose", and says what reads as "drawn together" is the snap.
- **I found no game that moves the player who didn't press toward the one who did** as a standing rule. Pulls on a target come only as parts of particular moves.

## 4. Leaving

- **Grounded games:** you leave by stepping out of the lunge's reach or cone. A lunge never chases past its distance.
- **The flying genre:** the lock stays on. You escape by a sidestep (free in one recent game), a timed vanish, or a dash that costs energy.
- **Ours matches:** a walk-out that clears on the third blow (free but exposed), LT + away for 15 ki (paid and clean), and the defender's stick live in a set piece (call 7).
- **The genre has one more answer:** slipping the close-in itself. That's question 1.

## Questions for Game Design, for A3

1. **Does the snap follow a defender who moves, or set off toward where he was?** It's the genre's agency lever. A fixed path can be slipped with the stick (call 7), and a homing one can't, which is why homing ones cost more. At 4,000 a second the snap crosses 12.5 bh in about 14 ticks and 20 bh in 23. At tier 4's 8,070, 20 bh takes 11.
2. **Should a press facing away from him still snap?** Every grounded game found limits the lunge to a cone in front, and one narrowed its cone by a fifth. Ours goes by distance only. A cone (or "not while the stick is held away") would stop a press from turning a fighter round on its own. That's half of Orb's "started turning on their own".
3. **A draw-0 arm in the trial?** It's one number, and it would show whether the snap alone holds fights together.

## What I couldn't find

- **Distances and speeds for the flying genre's middle-range dash,** which guides only name.
- **Any source on how strong a standing pull on the player who didn't press should be.**
