# A new Alpha audit, or on track? (the stand-in, 2026-12-21)

For the EP, on Orb's question of 21 December evening, as the EP relayed it: is a new Alpha audit necessary, or are we on track? This is my read as an estimate of Orb. It decides nothing. I read the alpha definition of 9 November (docs/ep/alpha/alpha-audit-specification.md §4), the audit of 13 November and Orb's answers to it, Orb's words since the restart of 28 November in docs/ep/vision.md, the playtest pages of 14 to 21 December, ADR 0014, 0015 and 0016, the tracker, np-status.md and today's commit log. I ran nothing.

## The answer

**No full audit. A light checkpoint, now, before the co-op work starts.**

The game is on track by the only measure Orb has been using: each copy Orb plays is better than the last, and Orb says so ("it felt great", "I'm excited to see how this continues"; and by the EP's relay tonight Orb called the code, design and playtests fantastic). The yardstick is what has failed. The alpha definition and its 35 exit lines are six weeks old, and Orb has changed the game under them at least nine times. So "on track for alpha" can't be answered in weeks today, by anyone.

## Why not a full audit

1. **It would inspect the healthy part.** An audit reads code, design and builds. By the EP's relay, Orb has just praised exactly those. The weak part Orb named is writing, and an audit doesn't fix writing.
2. **The target is moving.** The next pre-alpha copy has sixteen tracked items, most still landing. Three parts of the building physics went in today, switched off. An audit taken this week measures a game that won't exist in two.
3. **Its product is reading for Orb.** The last one cost about 18.5M tokens and gave 270 gaps, 100 briefs and twelve decisions. Orb has just said they want less workload, not more.
4. **The last audit's plan is still usable.** Its register and milestones don't need replacing. They need re-basing against what Orb has said since.

## Why not "carry on"

Because the bar itself is wrong in ways that cost work if left.

| The 9 November bar says | What Orb has said since | Effect |
| :--- | :--- | :--- |
| Two outside friends on Steam Decks (X-01, X-18, X-19, X-22, X-24) | The two friends are on a Mac and on Linux (20 Dec). No Deck has run the game. No target machine (ADR 0013) | Five exit lines point at testers who don't exist |
| "Mac comes after Alpha"; the browser stays for private looks | A Mac copy is the first friend copy; no browser version at all (ADR 0016) | Platform lines reversed |
| LAN only; online after launch (vision, 28 Sept) | Online hosted play in the next pre-alpha copy (20 Dec) | A large item moved from after launch to now |
| A beam "escapable by moving off its line", tested by a sidestep (X-16) | No side-step tactics (ADR 0014). Beam struggles straight, head-on, dramatic (21 Dec) | X-16 tests something Orb no longer wants |
| Signatures on RT + RB + flick and RT + flick (X-13, X-17) | RT + B is out; the signature is the right-stick beam held to its top | Two lines test dead inputs |
| Buildings and bystanders damaged; nothing about collision | Buildings collide (ADR 0015); hard-hit fighters are ballistic and go through (20 Dec) | A whole physics stack that no line measures |
| Every pillar in a normal match, pillar 5 included | Pillar 5 leaves the fight (ADR 0014) | Lines to drop |
| A horde mode as one mode of eight | Pile-On is the mode Orb plays, and seven of Orb's 20 December asks are about it. Co-op set-ups (about 16M) and the clash re-cut (about 10.5M) follow | The centre of the game has moved |
| Two fighters, current looks fine | A saved aura per player; a made fighter with its own moves, hair, forms and size (toy only); bodies that change with a form | Nobody has said which of these alpha needs |

Also:
- **The tracker says "A2 (now)".** The team is building the next pre-alpha copy, which the tracker carries as "not sized, no date". A3's rows (the beam you dodge, signature inputs, the pull into a close fight) describe a fight Orb has since redirected.
- **The date is from before all of this.** Mid-February to the end of March 2027 was estimated on 6 December. Since then: the next pre-alpha list, online, two ADRs of new physics and platform work, co-op, the clash, the world generator push and a second graphics tier.

## Against the bar: done, in flight, missing

**Done, in the copy Orb can play (790c2477):** a Windows desktop copy; Pile-On for one or two over LAN on separate screens; a saved aura; host wave count; tougher enemies; reliable launches, juggles and slams; charge-ups and beams in Pile-On; big planets that load in steps; building placement fixes, see-through buildings, collapse in sections; fallen fighters lying where they land; the camera tilt; the right stick for attacks only. That is six of the seven items on Orb's 20 December list; online is the seventh.

**In flight:** online play between two homes; the Mac and Linux friend copies and their checklist; fighters through buildings (three parts on main, off); the partner inset (built, off); D-pad Up and rings that part and rejoin; the planet made on a thread; the planet preview's options into the game; camera-turn frame drops in cities; the Forward+ tier (plans only); co-op set-ups and the clash (designs only); the game-speed pass (not started).

**Missing, or not counted since 6 December:** the eight modes from the menu on two platforms (X-05; LAN 2v2 and couch 2v2 unmentioned by Orb since November); difficulty bands (X-06); the move table with no dead cell (X-03); the energy, stamina and health page (X-15); soak, replays across builds, crash capture, rollback of a bad build (X-25, X-27, X-28, X-30); the newcomer's seven steps on a second platform (X-18 to X-21); the marketing archive (X-34). I don't know the state of most of these, and I doubt anyone does without a count. That's the argument for the checkpoint.

## Risks, in the order I'd worry

1. **Scope grows and nothing leaves.** Since 28 November Orb has added roughly twenty large asks and removed two (pillar 5 in fights, the browser). Each was right. But alpha has no line that says "this is in, that is after", so every new idea is silently alpha work. Orb says "no rush", which is fine if it's chosen. Today it's happening by default.
2. **Orb's hours.** They are the scarcest thing on the project. The Urgent folder holds eleven pages with no answer typed in them, and Up Next holds about forty-five, some from October. Every unanswered page is a decision the team guesses at or waits on.
3. **Writing.** The 322-line voice master is switched off, Narrative is idle, the names are placeholders, the lore sits in Someday, and the one writing note from play is "very bad phrasing". If alpha's bar includes story or spoken lines, Orb becomes the writer and editor. Orb has said they don't want that.
4. **Switch debt.** The 13 November audit's largest finding was that main wasn't the game Orb plays. It was closed on 22 November. It's back in a new shape: Orb's state is a list of about fifty trial rows, everything new lands off, and the friend copy is built from that list. CI now runs Orb's state, which is the right guard. But no date says when Orb's state becomes main's default, and the pile grows each day.
5. **The friends' playtest has no content line.** It's after New Year. Co-op, the clash, the speed pass and the building physics could each slide into it and push it out.
6. **Two graphics tiers.** Every look change will soon need three pictures at its gate. That's affordable only if the richer tier starts after the next pre-alpha copy is out.
7. **Frame drops on camera turns in cities.** Orb raised it on 19 December. The cause is known, the fix isn't in.

## What the checkpoint is

| Piece | Who | Size |
| :--- | :--- | ---: |
| "Alpha, as Orb means it now": the 9 November definition, each line marked kept, changed or dropped, with Orb's words cited. One page | The stand-in | 0.2M |
| Orb's three answers on the on-track homework page (what alpha means, the Deck, writing) | Orb | 3 minutes |
| Re-base the register and tracker: strike rows ADR 0014 and 0016 killed, fold in the next pre-alpha list, ADR 0015, co-op and the clash; re-count the "missing" list above; a new range, or an honest "no date" | Production Ops, each director confirming its own rows | 1 to 1.5M |
| A count of the trial rows on in Orb's state and off on main, with a proposed day to make Orb's state the default | Tools | 0.3M |

About 2M in all against 18.5M or more, and nothing for Orb beyond the three answers.

**When a full audit is right:** once, when Orb says "this is the alpha's content" and the feature freeze starts. An independent read of the candidate then is worth its cost, because the target will hold still. I'd also call one if the re-count finds that more than about a third of the required rows can't be given a state.

## My pushes

1. **Do the checkpoint before co-op's 16M is briefed.** Otherwise the largest job since the audit starts against a bar nobody has re-read.
2. **Name the content of the friends' online copy now.** I think Orb would want: the 20 December list, the building physics if it's solid by then, and the beam at a flying enemy. Co-op's rest, the clash re-cut and the richer picture come after. That's Orb's call; ask it as one question once the on-track page is answered.
3. **Stop quoting a date.** Replace it with what the next two copies carry. Orb has said twice there is no rush, and a stale date reads as a broken promise.
4. **Cut Orb's Urgent folder to seven pages and rewrite START-HERE.md.** It's dated 7 December and names pages that aren't there. The list is in docs/ep/proposals/urgent-homework-2026-12-21/README.md.
5. **Take writing off Orb in one decision, not page by page.** If Orb says yes to answer 3: one plain-words pass over hints and captions by Narrative, in the homework pages' own style, checked by Legal as now. Orb sees a line only when it trips them in play. The partner inset's voice panel waits.
6. **Give the switches an end.** At the checkpoint, set the day Orb's state becomes the default on main, and make "lands off" the exception again.
7. **Ask Orb about two-on-two once.** Couch and LAN 2v2 are two of the bar's eight modes, and co-op's 2v2 piece alone is 5.5M. Orb hasn't mentioned 2v2 since November. I guess it's after alpha; I put that guess in front of Orb on the on-track page so it isn't taken by silence.

## What I didn't check

I counted nothing in the register myself, ran no build and no test. The "missing" list is the bar's lines I found no recent word on, not a finding that they fail. Statuses in "done" and "in flight" come from the LAN homework page, np-status.md (dated 20 December) and commit messages through 4cf921007.
