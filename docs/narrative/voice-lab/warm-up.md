# The warm-up: how our lines get as good as the ones Orb likes

Narrative, 2026-12-21, on the EP's brief (Orb, 21 December: "I want to get to a point where written lines you hand to me sound just as good as the ones handed to me by the Gemini model... help me understand how we could 'warm up' our teams writing capability"). Paper only. Written by Claude (Anthropic); see the AI disclosure in `what-orb-likes.md`.

## 1. The idea

Right now we do not know how often Orb finds one of our lines "AI-written" compared with a line they already like, because Orb has never flagged lines one by one. The warm-up is a small, repeated test that measures that, fixes what it finds, and says when to stop. It has three parts: **a writing routine** that makes the lines, **a blind round** that tests them, and **a graduation rule** that ends it.

## 2. The writing routine (how a round gets written)

The four steps are the "warm up". Most of what separates a flagged line from an approved one is in the first two.

1. **Read the calibration set first, every time.** Orb's twelve own lines, the twenty Gemini lines Orb called "miles better", the brawl picks, and every line Orb has liked since (rounds add to it). About 60 lines, read before drafting, never copied (`line-lint.json` R9).
2. **Start from a situation card, not from a quip.** For each slot write three things before a word of the line: *what just happened* (one visible thing: the elbow, the chin, the wind-up), *who it is said to* (the opponent, now), and *what the speaker wants from them* (a demand, a dare, a probe, an admission they take back). The line is that want, said out loud.
3. **Draft three for every slot. Keep one.** The first draft is the one that reads as AI. Write three different shapes (a demand, a question, a plain statement), cut two. Record the cut ones in the log; they are the best examples of what not to do.
4. **Then the checks, in this order:** `python docs/narrative/line-lint.py FILE.md` (no CHECK left unanswered); the pre-submit test (`what-orb-likes.md` section 7: say it aloud in one breath, to them, now, what it wants, which thing from this blow, no dash or setup or stock phrase, swap the speaker, vary the length); then the stand-in's pre-screen (section 4).

Gemini's lines stay a **control**, not a recipe: we do not copy their shape, because 41% of that master carries an em dash and 81% of its rewrites sit at 11 to 14 words. Whether Gemini drafts anything again is the EP's and Orb's call, and not needed for this test.

## 3. A round

- **Twelve lines.** Eight of ours and four **controls**: lines Gemini wrote and Orb chose (the brawl rewrites and the twenty), mixed in unlabelled. Once Orb has liked lines of ours, those join the control bank, because the best control is what Orb actually likes.
- **Same fighters and moments in both groups.** A control and one of ours answer the same moment, where a control exists. A round covers four moments, two fighters.
- **Marks.** Two ticks per line: *reads AI-written* and *like it*, plus an optional rewrite and a word of why. About four minutes. The sheet says every line is AI-written and does not say whose.
- **The key** (who wrote what) is a separate file, held by the EP until the sheet is back.
- **Never repeat a line** from the master, from an earlier round or from the other fighter's block (the lint's near-duplicate check is by eye for now).

## 4. The stand-in's pre-screen (before Orb sees a round)

The stand-in reads each round as Orb would, one pass, quickly, and strikes any line that:
1. makes them wince, or sounds like writing;
2. fails the swap test (works for any fighter);
3. is a near copy of a line in the master or an earlier round;
4. makes the Protagonist apologise or the Rival respect, or aims at an object (the standing rules);
5. leans on a Legal-reviewed word (c10 tiers).

A struck line goes back to Narrative for a new draft. The stand-in writes **one taste note per line** (kept in the round's key, not shown to Orb). The stand-in's strikes are logged: if the stand-in strikes many of ours and none of the controls, the writing has not warmed up yet and Orb is not asked.

## 5. Scoring and graduating

Per round, per source, count: **flagged** (reads AI-written), **liked**, **rewritten**. Keep a log (below).

- **Flag rate** = flagged / lines. **Like rate** = liked / lines.
- **A fighter graduates** (their lines may be written in bulk, still passed through the lint and the stand-in) when, over the last three rounds that include that fighter: **our flag rate is no higher than the controls' flag rate**, our flag rate is **under one in five**, and our like rate is **within ten points of the controls'**. If the controls are never flagged, the bar is one flagged line of ours in the last twelve.
- Samples are small (eight of ours a round, four controls, split between two fighters), so **one round is a signal, not a verdict**. Three rounds are the verdict.
- **If a round fails,** the next round goes to the common feature of the flagged lines. Each flagged line is tagged with the tell it carries; two flagged lines sharing a feature add that feature to `line-lint.json` (`tells_machine` or `tells_human`), and the lint then catches it for every writer.
- Orb's own rewrites and reasons override every rule here. A line Orb rewrites is added to the calibration set at once.

### The log

| Round | Fighters | Moments | Ours: lines / flagged / liked | Control: lines / flagged / liked | Stand-in struck | Next |
| :--- | :--- | :--- | :--- | :--- | ---: | :--- |
| 1 | Protagonist, Rival | perfect block, heavy blow taken, launch given, flurry taken | 8 / ? / ? | 4 / ? / ? | | |

## 6. The plan, with the moments heard most

Order follows how often a player hears a beat (`situations-that-happen.md`).

| Round | Fighters | Moments |
| :--- | :--- | :--- |
| **1 (written)** | Protagonist, Rival | perfect block 7.0 a match, launch 3.8, heavy blow taken 3.3, flurry taken 3.0 |
| 2 | Protagonist, Rival | taunt 4.2, low-health swing 4.3, heavy blow landed 1.8, signature taken 1.9 |
| 3 | Protagonist, Rival | first blow, a whiff, after a chain, plus the lines Orb flagged in 1 and 2, rewritten |
| 4 | Empress | the round-1 moments. She has no controls from a marked sitting beyond seven brawl lines, so her first round is mostly Orb's reaction |
| 5 | Cyborg | the same. 53 of 54 of his lines were replaced; his pattern is the least known |

Rounds are small on purpose: one a sitting, no more than one a day, and they stop as soon as a fighter graduates.

## 7. What each round costs

Orb: four minutes of marks. Narrative: about three drafts per slot (36 for a round of twelve, 24 of them for ours), the lint, the notes. The stand-in: one read of twelve lines. Round 1 is written.

## 8. What would make this wrong

- **Orb flags from habit.** If Orb flags everything, both groups flag and the test says nothing. The controls guard against it: a control flagged as often as ours is the answer, not a failure.
- **Orb likes lines for different reasons round to round.** The log keeps Orb's reasons; the calibration set grows with them.
- **We write to the lint.** A line can pass every check and still read as written. The stand-in's pre-screen and Orb's flags are the real test.
- **The controls carry tells too** (round 1: "Ooh,", "Don't tell me", "Strictly"). That is deliberate: Orb chose them, so if Orb flags them the lint and Orb agree, and if not, the tell lists are too strict.
