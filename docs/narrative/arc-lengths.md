# Arcs of one to four episodes: what the story needs

Owner: Narrative and Fighter Identity. Version 1, 2026-12-10. Paper only. For the stand-in's `docs/ep/proposals/menus-campaign-arc-lengths.md`; Game Design rules the rewards. **Templates and examples, not canon:** Orb writes the universe, the villain is always a roster fighter, and no example adds lore.

Today's arc is three episodes: a pilot, a middle, and a finale at the arc boss's home, joined by "Previously on" and cliffhanger cards (`campaign-templates.md`).

## 1. One rule for every length: the villain is built in three steps

**A sign, then a meeting, then home.** The sign is something the villain has done to a place, seen before the villain is. The meeting is the first fight or face-off. Home is the finale, on the villain's ground. A length only changes where the three fall.

| Length | Sign | Meeting | Home | Extra |
|---|---|---|---|---|
| **1** | Stage 1 | Stage 3 | Stage 5 | |
| **2** | Episode 1, stage 1 | Episode 1, stage 5 | Episode 2, stage 5 | |
| **3** (today) | Episode 1 | Episode 2 | Episode 3 | |
| **4** | Episode 1 | Episode 2, and it goes the villain's way | Episode 4 | Episode 3: a side changes |

**When the player wins the meeting, the villain still leaves** (Game Design, `docs/design/rulings-2026-12-10.md`, provisional). The win pays in full, a line plays at the edge, the villain flies off over the horizon, the player keeps control and chasing starts nothing. In the four-episode arc, "it goes the villain's way" is told by that beat, never by rigging the fight.

## 2. What each length needs beyond today

| | **One episode** | **Two episodes** | **Four episodes** |
|---|---|---|---|
| **Story pieces** | All three villain steps inside five stages; a short **tag** after the finale | An opener and a finale with no middle: the twist (stage 3) must give the villain's reason; one thread opened and paid | Two middles with different jobs; up to two threads; a turn at the halfway point |
| **"Previously on"** | None | Once, opening the finale | Opening episodes 2, 3 and 4, each naming one thing only |
| **"Next time"** | None. A closing card that promises nothing: "Another day, another planet." | One card, straight to the finale: who and where | Three cards, each a different kind of news: **who** (after 1), **where** (after 2), **the finale** (after 3) |
| **New templates** | `tag` (the after-the-finale moment) | `next_time` for a straight-to-finale | `midpoint` (the villain gets what they came for), `next_time` by position |

**A new slot,** `arc_len` (1 to 4), beside `episode`, which now runs to 4. About a dozen new templates in all, written once the lengths are agreed. A "next time" card only ever says what the run state already knows (who, where, which episode), so it cannot promise something that does not happen.

## 3. How a four-episode arc avoids padding

1. **Every episode has one job** you can say in a sentence: the sign; the villain gets ahead; a side changes; settle it. An episode without a job is cut.
2. **Every episode ends with the planet changed,** and the next one opens on that change. The globe already keeps the damage, so the story reads it back.
3. **The villain is fought twice, not four times** (episodes 2 and 4). Episodes 1 and 3 end on someone else, so the finale is still wanted.
4. **No template twice in one arc,** and no two episodes with the same kind of stage 3 or stage 5.
5. **Two threads at most,** both paid by the finale.
6. **A lost episode swaps a stage, it never adds one** (the training drill and the rematch already do this).

The design warns that story pieces start to repeat in about the third episode with the launch cast. Rule 4 holds only if I add about four templates to each family; without them, four episodes will feel like a rerun.

## 4. How a one-off still feels like an episode

It keeps the anime's shape whole: **a title card, a cold open with trouble already there, all five stages, a finale on someone's ground, and a tag.** The tag is a quiet two lines after the win, the part of an episode where the characters just are. It never ends on a cliffhanger, because nothing follows. It carries the side-episode number the design gives it.

## 5. Three examples on planet 7 (placeholder lines; the player is Grist)

### One episode: "Cranes at Sunwaste" (villain: Bolus)

| Stage | Piece | Line |
|---|---|---|
| 1, sign | Cold open | Radio: "Something is stripping the cranes outside Sunwaste." |
| 2 | Rise | Radio: "The trail runs east, toward Netmend." |
| 3, meeting | Twist | Bolus: "Good steel out here! Stay out of my way!" |
| 4 | Escalation | Radio: "He's turned for the docks at Netmend." |
| 5, home | Finale in the Sunwaste yard | Bolus: "My yard, my scrap! Come take it, lunch!" |
| Tag | After the win | Grist: "He'll be back. Help me stack these cranes first." |

### Two episodes: "The Anvilfell Climb" (villain: Loupe)

| Episode | Job | Lines |
|---|---|---|
| **1. The Marks** | Sign and meeting | Radio: "Someone's carving rank marks into the rock above Kilnstead." / Loupe, leaving: "Climb Anvilfell, if you want a real answer." |
| Next time | | Radio: "Next time: Loupe, at the top of Anvilfell." |
| **2. The Top** | Settle it | Radio: "Last time, Loupe walked away above Kilnstead." / Loupe: "Up here, there's nowhere left to climb." |
| Tag | | Grist: "That was your best one yet. Again sometime?" |

### Four episodes: "Banners on Furrowlea" (villain: Empress Orza)

| Episode | Job | Lines | Next time |
|---|---|---|---|
| **1. Overnight** | The sign: banners across Furrowlea. Ends on someone else | Radio: "Banners went up across Furrowlea overnight." | **Who:** "Next time: the Empress comes to collect." |
| **2. Annexed** | The meeting, and she gets ahead: Furrowlea is hers | Orza: "Hahaha! We annex this field, rat. Kneel!" | **Where:** "Next time: her banners reach the gates of Bellgate." |
| **3. Second Place** | A side changes: Loupe joins, for a reason of his own | Loupe: "I'm not helping you. She ranked me second." | **The finale:** "Next time: it ends where it began, on Furrowlea." |
| **4. The Field** | Settle it | Orza: "All our court on one field, and one rat!" | Tag: Grist: "Come on, help me take these banners down." |

Titles are placeholders. The lines keep the voice rules; no line counts or names anyone lost, and "damaged" or "fallen" would only ever describe a place (RL-387).

## 6. For others, and for Orb

- **Game Design (answered, provisional):** the villain may leave after a won meeting, as a beat only; a one-off's finale stays at its stage's own power step, and tier 5 and the catastrophe stay with the finales of arcs of two or more.
- **UI:** the title card, the "next time" card and the tag; no new screen.
- **Orb:** should a one-off end on a quiet tag, or on a tease? Should the villain be revealed in the "who" card, or stay unseen until the meeting?
