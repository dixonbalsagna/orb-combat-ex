# The player picks how the match ends (ADD-A6-01)

Owner: Game Design, 2026-12-13. **Paper only.** Read in the data and the code; nothing was run.

**Orb, 29 November:** "the player should be in charge of choosing which finisher to end the game with. a player could also end the game with an attack that is not a finisher."

**In one line:** there's no menu and no prompt. **The blow you win with is the ending you get,** and a blow charged to full needs no finisher.

## What happens today

1. A fighter on the brink ("NEARLY BEATEN") has to be opened by one decisive win. He staggers, and the card says "A finishing move can end it."
2. The rival's next decisive win starts his finisher by itself. The data picks it by fighter: one each, the Protagonist's with energy, the Anti-hero's by hand.
3. The fighter on the brink falls, or he "HOLDS ON" and has to be opened again. *(Corrected the same day: this said he fights for it on three pulses. Those are scored but never shown, and a person's presses stop counting: `rulings-2026-12-13.md` §2.)*

So the player earns the ending but never chooses it.

## What the player does with their hands

Once the rival is open, keep fighting. Whatever wins the next exchange decides the ending:

| You win it with | The ending |
| :--- | :--- |
| **Any blow by hand:** an X or Y string, a riposte, a clash, the launcher, a part-charged B | **Your finisher by hand** |
| **Energy:** RT's attacks, a beam, a charged shot, a beam struggle won | **Your energy finisher** |
| **A blow by hand held to full:** B or the right stick, let go after the full flash | **No finisher.** Your own blow is the last one, and he flies the way you sent him |

- **Why this:** nothing new to learn and nothing over the fighters. The choice is made by fighting, in the time the opening gives. Someone who only presses X still gets the show, which the other player called "really cool".
- **Why the full charge is the plain ending:** it's the one blow nobody lands by accident, and it already sends him across the map. A match that ended on a stray jab would be a let-down.
- **The odds are the same for all three.** He can hold on against your own blow too, at the finishers' 35% (`rulings-2026-12-13.md` §2; first written as 30%), with the same tilts. The full charge is also harder to land, so choosing it is for the picture and not for an edge.
- **The computer keeps its own finisher, always,** so computer matches don't change.

## How it sits with the cues there are now

| Cue | With the choice |
| :--- | :--- |
| The brink card, his stagger and dropped guard | Stay. The opening is still the moment you're told |
| "A finishing move can end it." | Says both: "Finish him, or charge a blow to full and end it yourself." Words are UI's and Narrative's |
| The "FINISHER" banner, the freeze and zoom | Stay for the two finishers. The plain ending has neither: the hit, the flight, the K.O. |
| "HOLDS ON" | All three. After a plain blow he's hit, he flies, and he gets back up |
| The rule "a match ends only by a finisher" (`spec-wounds.md` §1) | Becomes **"a match ends only on an open fighter"**. Stray damage still never ends one, and every K.O. still follows the brink card |
| Reading the finisher's kind when he opens you | That part of the spec was never shown on screen. The kind isn't known until the winning blow lands, so the finisher's own wind-up has to show it |

## The smallest first version: your own blow can end it

**Only the third row of the table, behind one switch, off on main.** The finishers stay exactly as they are.

- **Encounter:** where a decisive win would start the finisher (`DirExchange.decisive`), if a person won it with a full B or the stick's full hold, skip the finisher. Draw that 35% once. He's K.O.'d with the launch already flying, or he holds on and the opening closes. The finisher's last blow already ends in this order: hit, launch, K.O.
- **UI:** the one line on the card.
- **Camera:** look at the K.O. shot on a long flight. *(Looked at the same day: it needs work. "How the K.O. plays", below.)*
- **No new art, sound, input or button.** The computer never uses it, so computer matches play the same.

**What QA reads:**
- every K.O. follows an opening or the time cap;
- in 200 staged full charges on an open rival, none starts a finisher and he holds on in 28 to 42 of 100 (before the tilts);
- every other win still starts the finisher;
- switch off, nothing moves.

**What Orb is asked, after a duel:** "Did the match end the way you meant it to?"

## How the K.O. plays (ruled 2026-12-13, on Camera's timing)

**The length comes from the flight, not from the slow motion.** This is for your own blow only. The finishers and today's 3 seconds before the match-over card don't change.

Camera staged 224 of these endings. With today's slow motion the body lands 7.8 s after the hit in the middle, and 16.2 s at the longest.

| | The ruling |
| :--- | :--- |
| **Slow motion** | **0.6 s of fight time, about 1.7 s on screen,** at the same third of full speed. It covers the hit and the body leaving. Then the flight runs at full speed |
| **He lands within 9 s** | The camera follows him down, holds 0.8 s on where he hit, then goes to the winner |
| **He won't land within 9 s** | **Don't wait for him.** At about 5 s, with him still going, the camera turns to the winner. If Camera can't tell ahead of time, the 9 s limit does it |
| **The card** | Opens about 1.2 s after the winner is in the picture. So about 3 s after the hit for a blow straight down, about 7 in the middle, never more than 11 |
| **Skipping** | **The winner's press opens the card at once.** Any face button, or the attack keys, pressed fresh after the slow motion ends. The loser's press does nothing |

**Why 0.6:**
- Orb set slow motion at 2 of 10 (1 October) and didn't pick it for the biggest impacts. 6.3 s of it is the finishers' number carried over, not a choice.
- It's enough to see who was hit and which way he went, which is what the player did.
- By arithmetic on Camera's figures, a send toward lands in about 3 s in place of 4.7 to 6.4, and one straight down is the same 1.2 s.

**Why not wait out the long ones:** a send straight up lands at about 8.6 s in the middle. A flat 9 s limit would hold the player for 9 s and then cut away just before many of them land, which is the worst of both. Leaving early, while he's still climbing, says "he's gone".

**About the skip:**
- It's the winner's moment, so only the winner can cut it short. Two people on one PC are never robbed of it by the loser's mashing.
- In a one-on-one the game reads no presses after the K.O., so a press there can't do anything else.
- **The press that skips must not also choose "Play again",** which is lit first on the card. The card takes nothing until that button is up.
- No words on screen for it. Everything ends by itself.
- **On two PCs there's no skip in the first version.** The card stops both, so one press would freeze the other player's picture. Both cards open on the timer.

### Two against two

| | The ruling |
| :--- | :--- |
| **The first one out, the match going on** | The same 0.6 s of slow motion, in that fight only. The partner's fight never slows and never loses its picture. **The camera doesn't follow him to the ground:** when the slow motion ends it eases back to the winner, who can act from that moment. No card and no skip |
| **The last one out** | As one against one: followed, then the winner, then the card. The skip belongs to whoever threw the blow |
| **The last two, one on each side** | They mustn't wait for a body to land. Today their fight can't form until the one who was knocked out has come down (`SimStage.rejoin`), which these flights would stretch to 12 s. Simulation's to fix before two against two is offered, and not for the alpha |

### What each needs

- **Simulation or Encounter:** the slow motion's length as a number beside `ownEnding.enabled`, 0.6. Today it's 2.2 written in `sim.gd`. Every other K.O. keeps 2.2.
- **Camera:** the follow, the early turn and the winner's shot. How it moves is Camera's, eased as Orb asked.
- **UI:** the card waits for Camera's word and not the fixed 3 s, with 11 s as the stop if no word comes. The skip is UI's too.

**If time is short for the alpha:** the 0.6 and the card that waits are needed, because at 3 s the card would open over a body still in the air. The 9 s limit can stand in for the early turn. The skip can follow.

**Levers, after Orb sees it:** if it drags, 0.6 goes to 0.3. If the jump back to full speed shows, ease it over the last 0.2 s and don't lengthen it. If the winner's shot feels like waiting, the 1.2 s goes first.

**QA reads:** in 200 staged endings, the time from hit to card is at most 7.5 s in the middle and never over 11. No card opens over a body still being followed. A press held through the hit, and a loser mashing, never skip.

## Is it cheap enough for the alpha?

**This first version, yes, if Encounter sizes it at a day or less and Camera finds the K.O. shot holds.** It's a branch, a line of words and a check, and it gives Orb the second sentence of the ask. It shouldn't push out anything the alpha needs.

**Choosing between two finishers: after the alpha.** The rule is cheap, but the content isn't. Each fighter has one finisher, so each needs a second one:
- the Protagonist by hand, the Anti-hero with energy: beats (Combat), poses (Animation), shots (Camera), a name (Narrative) and Legal's read. Combat's list for the character toy already names the shapes to start from (`docs/combat/character-toy-lists.md` §3);
- a fighter a player makes picks two finishers in the toy already. This rule is how those two would be used in a match.

## Not decided here

- **Two-on-two** takes the same rule, with each rival ended on his own. *(How each K.O. plays there is ruled above.)*
- **Pile-On** has no brink and isn't touched.
- **Someone who can't hold a button** still has both finishers, and the latch setting reaches a full charge.
- **A beam held to its last stage as a plain ending:** with the two finishers, if Orb wants it.
