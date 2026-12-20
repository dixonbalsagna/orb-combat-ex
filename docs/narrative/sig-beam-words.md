# The signature is a held beam: the words

Narrative, 2026-12-20, on the EP's brief (Game Design `rulings-2026-12-20.md` §7). Proposals only: `ui/data/reads.json` is Encounter's (in their sig-off-face park), so the EP passes these on. Legal reads after.

## 1. UI's two new lines: yes

| Line | Verdict |
| :--- | :--- |
| How to play's plan line: "...hold power, charge a beam to its top for your signature, transform." | Yes. |
| The Controls page: B is "Big blow", help "A slow, hard blow. Your signature is a beam held to its top." | Yes. |

## 2. The guided match's sixth beat (`reads.json`, `b6.*`): redone

Orb called the first nudge "very bad phrasing", so the whole set is redone: plain, said the way a player would say it. My pick is first in each row.

- **"Charge up"** is the verb. It's what the Power button does, and the HUD's own word.
- **"Full"** is the word for the beam's top. The game already says "Full! Let go to knock your rival back." in a beam struggle.
- **"Power"** is named only in the nudge, since it's the action's name on every device.
- **No number.** The price varies 20 to 50.
- **"Signature"** comes up in the hint or alt0, so "Signature away" lands.

| Line | Now | Options (pick first) |
| :--- | :--- | :--- |
| `b6.hint` | Charge, then call your signature. | 1. Charge up, then hold a beam until it's full.<br>2. Charge up. A full beam is your signature.<br>3. Hold a beam until it's full: that's your signature. |
| `b6.alt0` | Charge until you have enough, then call your signature. | 1. A full beam is your signature. Charge up and hold it.<br>2. Charge up, then fill a beam. A full one is your signature.<br>3. Your signature is a full beam. Charge up, then hold. |
| `b6.nudge` | Your signature needs a full 45 Charge. | 1. Hold Power to charge up. Then hold a beam until it's full.<br>2. Charge up first. Then hold a beam until it's full.<br>3. Keep holding the beam. It has to fill up. |
| `b6.done` | Signature away. Watch it land. | Unchanged. |

Assumption: the beam's top reads as "full" on screen. If the HUD shows it another way, say "max" or the HUD's word.

## 3. The last stand's "Free signature, {n} s" card: reads right

"Signature" is still the player's word, now for a beam held to its top, and the card is also what a player reads about a rival's free signature. How to play and the beat above teach what a signature is, so the card needs no change. If an extra anchor is ever wanted, "Free signature beam, {n} s" does it.
