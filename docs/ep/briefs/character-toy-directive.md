# Directive: the character toy

From the EP to Orb's stand-in, 2026-11-30. Orb asked for it on 2026-11-29 (docs/ep/vision.md, the grown-fighter words). The design to build is the stand-in's outline, docs/ep/proposals/custom-character-toy-outline.md, which this directive accepts as written except where it says otherwise below.

**Goal (Orb's words):** "I want a prototype toy that works to give a rough preview of these customization systems."

## What is settled

1. **Your path.** You own `prototype/character-toy/` and nothing else in the repo. It holds one HTML file with no libraries and no network access, plus a README. It reads and writes no game file. This widens Orb's earlier one-toy exception, and Orb's words are the authority for that. Your docs stay in your proposals and notes, as before.
2. **The energy toy is VFX's.** Copy its drawing code into your folder, never edit `prototype/energy-toy/`. Say in your README which file and commit you copied from. I've told VFX.
3. **Workflows.** Build by hand. You may run one review workflow per sitting at the end, under 10 agents: one adversarial read of the toy against this directive and the outline. Report its token cost in your report (Orb asked for cost breakdowns on big jobs).
4. **How you check it.** You open no browser of your own. Take stills through `tools/machine/capture.mjs` only, one at a time, each with its time limit, at below-normal priority. Check that nothing of yours is still running before you end a turn. Stills of the toy contain no character art (procedural shapes only), so they may go in your folder's `img/`. They are never published.
5. **Seeded and repeatable.** Every offer comes from a seeded random stream: the same seed and the same clicks give the same cards. A dismiss draws the next three from the same stream.
6. **Original names only.** Every part, technique, venue and form name is ours. Never use a franchise name, move name or catchphrase, even as a placeholder. Legal's rows from the moveset generator apply.
7. **Inputs from directors.** I'm briefing these now. Each sends its list to me, and I forward them to you before sitting 2:
   - Combat: grab parts and special-attack techniques, each with a rough price.
   - Animation: which grab and throw poses exist, and which strikes both bodies share.
   - Game Design: the budget rule, and what a dismiss should cost in the game.
   - Narrative: what the dojo, the temple and the laboratory are in this world, and who runs them.
   Sitting 1 uses placeholders and doesn't wait for them.
8. **Legal.** Your three flags (the homing mine against "never move toward people", lookalikes assembled from transformation looks, and the names) go to Legal from me. The toy may show a homing mine as a placeholder. Mark it "pending Legal" on its card.
9. **Orb's open questions** (outline section 8) stay open. The toy uses your stand-ins: a feat tick box, a wildcard read as "any track, or one card that changes two things", and an ending button. Ask Orb nothing directly about them. Put them under NEEDS FROM EP after sitting 1 and I'll ask, one at a time.

## Order of work

| Sitting | What | Done when |
| :--- | :--- | :--- |
| 1 | The screen, the data model (one data block of tracks, parts, techniques and prices), the three venues with three cards and Take or Dismiss, the sheet in plain words, the energy look with beam and blast (a re-rolled aura re-rolls the beam, per Orb), the transformation ladder (locked on playthrough 1; level 1 only after the feat tick), the three-way ending button, export and import in section 13's made-fighter shape | Orb can open the file by double-click, click each venue, take and dismiss cards, see the sheet and the aura change, and save and reload a fighter. Stills of each venue's cards and of the ladder locked and unlocked |
| 2 | A Play button for each track: grabs, the special energy attack, signature, both finishers and the style strings as stick-figure key poses. The directors' lists replace your placeholders | Each track's Play shows its change on the dummy. A changed part changes what Play shows |
| 3 | The game's real pose names and catalogue ids in place of stand-ins, where the lists give them | The export's ids match the landed catalogues, or are marked as new |

Re-estimate sittings 2 and 3 after sitting 1. Report after each sitting with the standard format and the token cost. I put the toy in Orb's homework after sitting 1, with a short note on what to try.

## Acceptance for every sitting

- It opens offline by double-click in Chrome, with no console errors.
- Same seed and same clicks give the same offers.
- Export, then import, gives the same fighter.
- No character art, and no franchise names; the content screen passes on the folder.
- Nothing outside `prototype/character-toy/` changed.

## Constraints

- The alpha plan doesn't move, and own moves stay after the alpha.
- The toy's prices and numbers are placeholders, not balance. Say so on the screen in one line.
- Directors take briefs only from the EP: send what you need from them under NEEDS FROM EP.

Return: SUMMARY, CHANGES, DECISIONS, NEEDS FROM EP, RISKS, NEXT, and the token cost.
