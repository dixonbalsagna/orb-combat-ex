# Orb's five dials (for your own copy)

Made with AI assistance. These work only in a copy that has the extra keys on (your own copy does). Press a key and the step shows at the top of the picture for a few seconds, in yellow. **Shift with the key goes one step back.** Each has three steps and goes round.

| Press | What it changes | Steps |
| :--- | :--- | :--- |
| **F5** | How fast a new enemy comes in after you knock one down, and how long the gap is | 1 as it was on 13 December (quick refill, a streak in) / **2 as the game's own file says** (where it starts) / 3 slower (a longer gap, a gentler entrance) |
| **F12** | The most the picture may move while a fight is on | **1 as it is now** (where it starts) / 2 one step lower / 3 two steps lower |
| **Ctrl + F12** | How the picture follows your lunge | **1 today's** (where it starts) / 2 the new one: it lets you travel further before it moves, then starts early and gently / 3 the gentler one |
| **Ctrl + F5** | Flying up: how much ground the picture keeps along the bottom (the height tilt) | **1 about a fifth of the picture** (where it starts) / 2 a little more ground, about a quarter / 3 less ground, about a sixth, and the picture tips less |
| **Ctrl + F4** | Flying up: the most the picture may tip down (the height tilt) | **1 22.5 degrees** (where it starts) / 2 a bigger tip, 30 degrees: ground stays in the picture much higher up / 3 a smaller tip, 15 degrees |

- **F3** shows all five at any time ("dials: ...").
- When you send in a report, its Settings line names every dial that is not on its starting step (for example `dial_arrival=3`), so we know what you were playing.
- **F5 changes the fight itself, not just the picture.** A match played with F5 off its starting step still gives its report file (F9, Save this match), but the file says `"replayExact": false`: its replay would not play back. Put F5 back to step 2 before a network test: in a network match it goes back by itself and does nothing.
- **The two tilt dials (Ctrl + F5, Ctrl + F4) do something only while the height tilt is on** (your own copy has it on). Fly up and watch the ground: each press changes where the picture settles. Ctrl + F4 took the place of a second way to press F4 (the feed), which did the same as F4 alone.
- F12, Ctrl + F12, Ctrl + F5 and Ctrl + F4 only change the picture. If a step says "this build's camera has no such switch yet", that part of the game isn't in your copy yet and the key does nothing.
- None of the five makes the picture flash or cut, so they work with Reduce flashing on.
