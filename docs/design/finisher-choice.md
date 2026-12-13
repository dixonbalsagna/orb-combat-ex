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
- **Camera:** look at the K.O. shot on a long flight. I can't tell from here whether it needs work.
- **No new art, sound, input or button.** The computer never uses it, so computer matches play the same.

**What QA reads:**
- every K.O. follows an opening or the time cap;
- in 200 staged full charges on an open rival, none starts a finisher and he holds on in 28 to 42 of 100 (before the tilts);
- every other win still starts the finisher;
- switch off, nothing moves.

**What Orb is asked, after a duel:** "Did the match end the way you meant it to?"

## Is it cheap enough for the alpha?

**This first version, yes, if Encounter sizes it at a day or less and Camera finds the K.O. shot holds.** It's a branch, a line of words and a check, and it gives Orb the second sentence of the ask. It shouldn't push out anything the alpha needs.

**Choosing between two finishers: after the alpha.** The rule is cheap, but the content isn't. Each fighter has one finisher, so each needs a second one:
- the Protagonist by hand, the Anti-hero with energy: beats (Combat), poses (Animation), shots (Camera), a name (Narrative) and Legal's read. Combat's list for the character toy already names the shapes to start from (`docs/combat/character-toy-lists.md` §3);
- a fighter a player makes picks two finishers in the toy already. This rule is how those two would be used in a match.

## Not decided here

- **Two-on-two** takes the same rule, with each rival ended on his own.
- **Pile-On** has no brink and isn't touched.
- **Someone who can't hold a button** still has both finishers, and the latch setting reaches a full charge.
- **A beam held to its last stage as a plain ending:** with the two finishers, if Orb wants it.
