# The warm-up: how our lines get as good as the ones Orb likes

Narrative, 2026-12-21, on the EP's brief (Orb: "I want to get to a point where written lines you hand to me sound just as good as the ones handed to me by the Gemini model... help me understand how we could 'warm up' our teams writing capability"). Revised the same day for the stand-in's additions (a) to (f) and Round 1's result. **Handed to the Voice Lines Director (ADR 0017), who owns this folder from now on.** Paper only. Written by Claude (Anthropic); the AI disclosure is in `what-orb-likes.md`.

## 1. The idea

We do not know how often Orb finds one of our lines "AI-written" next to a line they already like, because Orb has never flagged lines one by one. The warm-up measures it with a small, repeated, blind test, fixes what it finds, and says when to stop: **a writing routine** makes the lines, **a blind pre-screen** keeps a round from reaching Orb until it is good enough, **Orb's marks** score it, and **a graduation rule** ends it. Orb only marks.

## 2. The writing routine

1. **Read the calibration set first, every time.** Orb's twelve own lines, the twenty Gemini lines Orb called "miles better", the brawl picks, and every line Orb has liked since. About 60 lines, read before drafting and never copied (`line-lint.json` R9).
2. **Start from a situation card, not from a quip.** *What just happened* (one visible thing: the elbow, the chin, the wind-up, the body going through the wall), *who it is said to* (the opponent, now), *what the speaker wants from them*. The line is that want, said out loud. **Lines about bodies doing things win. Lines about destiny, limits, resolve or what the fight means lose.**
3. **Draft three for every slot. Keep one.** The first draft reads as AI. Write three shapes (a demand, a question, a plain statement), cut two, log the cut ones.
4. **Checks, in order:** `python docs/narrative/line-lint.py FILE.md` with every CHECK answered; the pre-submit test (`what-orb-likes.md` section 7); the blind pre-screen (section 4); only then Orb.

**"If a writer would be pleased with it as a line, suspect it"** (the stand-in). A line that earns a small smile on the page, a neat turn, a tidy image, is the line most likely to be flagged. Plain beats pleased.

## 3. A round, and its shape

- **Twelve lines.** Ours and **controls** mixed, unlabelled; the number of each varies from round to round (see "uneven groups").
- **Moments.** The ones a player meets most, **and the moments Orb plays now**: a juggle, a slam, a pass to a partner, a body through a building, crossed beams (`situations-that-happen.md` section 6). Not the old October list.
- **Marks.** Two ticks per line, *reads AI-written* and *like it*, and one optional box at the end for anything Orb wants to say. **No line asks for a rewrite and no per-line "why".** A rewrite from Orb is welcome and is logged, but never requested.
- **The key** (who wrote what) is a separate file the EP holds until the sheet is back.
- **Variety in the twelve, written down before drafting:**
  - at least **five different skeletons** (a command after a reaction, a question, a plain statement, a coaching remark, a concession that takes itself back, a dare, a threat of what comes next) and none on more than three lines;
  - **at most two lines end on a command, at most one is a question**;
  - **at least three one-clause lines** and **at least one over ten words**; not every line two beats of three to six words;
  - **no word or image used twice.**
- **Uneven groups.** Round 1's sheet gave away its own shape (every two-line moment held one control and one of ours). From Round 2 some moments are all ours, some all controls, and the count of controls is not fixed.
- **The stand-in cuts** any line with: a dash or comma pivot; a list of three; a simile inside a punch; an abstract noun; alliteration; a one-word appraisal; a stock phrase; a summary of what the fight means.

## 4. The blind pre-screen (before Orb sees anything)

1. **Every round goes first to the stand-in, blind.** The stand-in gets the sheet in the shape Orb will get it: ours and controls mixed, unlabelled, nothing about counts. It says, for each line, ours or Gemini's, and why.
2. **If it picks ours out better than chance, the round comes back and never reaches Orb.** Better than chance means nine or more of the twelve right (about 7% by luck), or the whole of ours picked out. A near miss goes to the stand-in's taste notes and a fresh draft of the struck lines.
3. **The stand-in also reports the controls Orb is likely to recognise** (section 5), and those are swapped before the sheet is placed.
4. **The stand-in's taste notes** (one per line) are kept in the round's key, never shown to Orb. The stand-in's pre-screen also strikes a line that makes the Protagonist apologise or the Rival respect, aims at an object, uses a c10 review word, or copies a line in the master or an earlier round.
5. **Round 1 failed here** (EP, 21 December): the stand-in picked all 8 of ours and all 4 controls (about 1 in 500 by luck). Seven of ours shared one skeleton (a short reaction, then a command), five leaned on a question, every line was two beats of three to six words, and the sheet's shape leaked. Round 1 never went to Orb.

## 5. Guarding against recognition

Orb approved the 322 Gemini lines and may know some. A control Orb recognises is liked because it is familiar, not because it reads human. The guards:

1. **Use the least memorable approved lines.** The control bank is the master's rewrites **except** every line already quoted in a homework page, in the "approved reference lines" of the master's context, in the brawl picks or the twenty (Orb read those closely), and any line with an image, a joke or a turn of phrase you could quote after one reading. What is left is plain lines of the median length.
2. **Never use a control twice.** The log keeps a used-controls list.
3. **Rotate the beat and the fighter** a control comes from, so Orb does not meet two from one place in a round.
4. **Do not edit a control.** An edited control is no longer what Orb approved.
5. **The stand-in names, per round, the controls Orb is likely to recognise.** Those are swapped out.
6. **Read the result for recognition.** If across three rounds Orb flags none of the controls and many of ours, suspect recognition, not parity. The clean answer is a round of **fresh, never-seen Gemini lines** as the control (the EP's and Orb's call, because it means asking Gemini again).

## 6. Scoring and graduating

Per round, per source, count **flagged** (reads AI-written), **liked**, and any rewrite Orb offered.

- A round is **at parity** when our flag rate is no higher than the controls', and our like rate is within ten points of theirs. If the controls are never flagged, at parity means no more than one of ours flagged. (With uneven groups, compare rates, not counts.)
- **A fighter graduates after three rounds in a row at parity by Orb's marks.** Not three out of four, not one good round. A round that fails the pre-screen does not count: it never reached Orb, so it does not break the run, and it does not extend it.
- On a miss, the next round goes to the shared feature of the flagged lines. Two flagged lines sharing a feature add it to `line-lint.json`, so the lint catches it for every writer.
- Orb's marks override every rule on this page. A line Orb rewrites goes into the calibration set at once.

### The log

| Round | Fighters | Moments | Pre-screen | Ours: lines / flagged / liked | Control: lines / flagged / liked | At parity? |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | Protagonist, Rival | perfect block, heavy blow taken, launch given, flurry taken | **failed**: stand-in 12 of 12 | not placed | not placed | n/a |

## 7. The plan

Order follows how often a player hears a beat, and now what Orb plays.

| Round | Fighters | Moments |
| :--- | :--- | :--- |
| 2 | Protagonist, Rival | a juggle catch, a slam, a body through a building, plus the taunt and the heavy blow landed |
| 3 | Protagonist, Rival | crossed beams, a pass to a partner (co-op), a perfect block, the lines flagged earlier rewritten |
| 4 | Empress | the moments of 2 and 3 she can meet; her first round is mostly Orb's reaction |
| 5 | Cyborg | the same. 53 of his 54 lines were replaced; his voice is the least known |

One round a sitting, no more than one a day, and they stop as soon as a fighter graduates.

## 8. What would make this wrong

- **Orb flags from habit.** If Orb flags everything, both groups flag and the test says nothing. A control flagged as often as ours is the answer.
- **Orb likes lines for different reasons round to round.** Their reasons, when they give them, go into the calibration set.
- **We write to the lint and the stand-in.** A line can pass every check and still read as written. The marks are the real test.
- **The stand-in learns our habits.** A stand-in that can tell ours from Gemini's after three rounds is a fair measure of what a reader can sniff; fix the lines, not the stand-in.
- **The controls carry tells too.** That is deliberate: Orb chose them. If Orb flags them the lint and Orb agree; if not, the tell lists are too strict.

## 9. For the Voice Lines Director: what is not done

- **The lint** has no check yet for several things the stand-in cuts: a comma pivot (the `T10` pattern finds only one form), a simile in the line, alliteration, a one-word appraisal at the *start* of a line, and the words destiny, limits, resolve, fate and spirit (some are banned already). `line-lint.json` and `line-lint.py` are yours now.
- **Round 1's draft** (`warm-up-round-1.md`, its key and `pending/provenance_warmup_r1.json`) is untracked and not placed. It failed the pre-screen; its lesson is in section 4. Use it or drop it.
