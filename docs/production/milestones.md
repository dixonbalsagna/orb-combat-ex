# Milestone tracker

_Live page. Last built from status.json for **2026-12-22**. It is rebuilt every two days when the Executive Producer sends status (tools/build-tracker.mjs; nothing on this page is typed by hand except the words in status.json). Production Operations keeps it; the Executive Producer is the only source of status._

**Nothing on this page decides anything.** The path to Alpha (docs/ep/alpha/audit-2026-11-13/04-path-to-alpha.md) is the audit's recommendation. Orb accepted the first group of the path's decisions on 2026-11-13 (table below); every other milestone, size and week range stays a recommendation until Orb approves it.

## Where the project is

**Milestone NP, "The next pre-alpha playable (Orb's list of 20 December)".** 20 rows: 1 not started, 2 briefed, 0 reported, 17 landed.

**Budget.** The week reset Sat 5 Dec; the previous week ended at about 80% all-models, start not known (EP, 6 Dec). All-models meter 8% at about 02:30 PST Sun 6 Dec; plan Ultra; next reset Sat 12 Dec 03:00 UTC (EP). The free extra weekly reset is still to use before 10 December. Weekly figures: token-record.md.

**Waves.** Wave 1 from Sat 28 Nov: combat directive briefs 1 to 3, GB-011, the picture faults, build 0.1.2 and QA's baseline, with the stand-in on the Look Profile. 

**Note.** **Re-based 21 December.** What alpha means now is on alpha-bar.md: the 9 November definition and exit lines marked kept, changed, dropped or waiting on Orb. The milestones below still group the audit's rows; the copies Orb plays now are tracked under NP. The token and week figures on this page date from before the re-base and are not a forecast; no date is quoted.

**Note.** A1 ended on 6 December (d47b8a2a), with its open lines carried into A2 (a1-finish-count-2026-12-06.md).

| Milestone | What it proves | Rows | Not started | Briefed | Reported | Landed | Tokens (path) | Weeks (path) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1 | Main is the game Orb plays | 77 | 12 | 5 | 12 | 48 | 55M | 2 to 4 |
| A2 | Safe to hand out; two real Steam Decks have run it | 41 | 5 | 1 | 19 | 16 | 34M | 2 to 4 |
| NP (now) | The next pre-alpha playable (Orb's list of 20 December) | 20 | 1 | 2 | 0 | 17 | not sized | no date |
| A3 | The fight's new rules, and LAN inside the game | 27 | 21 | 0 | 3 | 3 | 53M | 3 to 5 |
| A4 | Horde, teams, your own planet, the whole fighter | 19 | 16 | 2 | 1 | 0 | 57M | 2 to 3 |
| A5 | A newcomer on a Deck, alone; the last numbers settle | 16 | 16 | 0 | 0 | 0 | 16M | 1.5 to 3 |
| A6 | The Alpha candidate, frozen | 0 | 0 | 0 | 0 | 0 | 13M | 2.5 to 5 |

**Switch rows still differing between main and the 9 November build: 0 of 5** (2026-11-22). The count reached zero with GW1a, so it is no longer reported.

## The path to the alpha now: three lanes

Dated 11 December (first written Friday 4 December), from git (main 4f0566b6; s473, s475b, s476, s477, windows 6 to 11 landed since, to e6109a2bc) and the pages its commits name. "Switched off" means in main behind a switch that only a trial build turns on. A park is finished work waiting outside main. "Not seen" means no commit or park was found, not that no work exists. Package jobs: 10 done, 4 in progress, 2 not started. The combat directive's section 6 is on main behind trial switches (grab_charge, beam_trial, ballistic_shots, flee_rules, beam_segments), except Camera's a3 never-lost rules, held for Orb (EP, 2 December; ballistic shots 622f7c09).

### The package lane (A2: a safe package in two friends' hands)

_Source: docs/ep/reviews/A2-sprint.md_

| Item | What | Owner | State | Evidence, or what it waits on |
| --- | --- | --- | --- | --- |
| A2-1 | Land the medium planet (GW1c) and take the five records on it | EP; Tools, Simulation, Camera | done | GW1c landed, build 0.1.1 (ac4ba152); all five records seen (0c87f354, c741c4ec; Camera's chase record 9ebfb9c7, taken on e3050aa0, not the landing commit). That record had one chain row failing with switches on; chase-keep-up fixed it (161fa537: 258 checks pass with switches on, docs/camera/runs/chase-keep-up-cam). Golden windows 2 and 3 have landed on top (af3c46a8, f7444032). Who and park: EP; Tools, Simulation, Camera. |
| A2-2 | Camera's picture window: safeguards, door fixes, the split-sooner switch | Camera; Rendering | done | Split setting, safeguards, door fixes (0e3b7db3, fbf33d4c); zoom jumps (f13134c8). Orb has not said which split they want. Who and park: Camera; Rendering. |
| A2-4 | The package chain: testers' words file, refusals, upload and roll-back | Tools | in progress | Testers' words, refusals, upload and roll-back landed (2d2153a8, 186aa252, b154aea2); packed developer keys are now refused (89794311); report words updated (1ef4f649). An added override.cfg, extra .pck or unlisted file in the folder is refused (e9c6db34, RL-320). The same refusal for a file put in the zip or tar beside the folder landed in window 4 (0ab6d5e8). Left: the words file leaves draft on Orb's recorded yes; Orb's report-channel line; Orb's recorded approval; no package built for real; rehearsal waits on Orb's store sitting. Who and park: Tools; no park. |
| A2-5 | The two-hour soak, Windows and Linux | QA; Tools | done | Two-hour soaks pass on Windows and Linux (7570ccd6, 68d5b9f3). Who and park: QA; Tools. |
| A2-6 | The one-press Deck bench for a tester | Performance | done | Kit built (02142700, 7d098f87, f76bfa21); Linux headless self-test passed (CI run 46509842344 on 9c2cce86). Cleared on conditions (RL-319): the first look on a real screen is in Orb's homework and comes before any friend gets it. No Deck run yet. Beam width costs +3.8 ms on the heaviest flight frame on the built-in Radeon, against a budget of 1.0 (60e9f174); the Linux self-test is on record (d4fa3ddf). 2 December: with VFX's cut the added cost reads +2.16 ms (1cdfe064); with VFX's two steps +0.46 ms, inside budget, provisional (fe559f74). Both were measured on parked work, not on main. Window 4 landed on 2 December; no cost reading on main after it is cited here. 3 December quiet window, on dc7f4253: the aura adds 0.31 ms, but the beam-width fixes are not on main, so the heavy flight frame there reads +4.12 ms against 1.0 (84f2563a). Who and park: Performance; Legal. |
| A2-7 | UI's package batch: report panel on the pad, settings survive a restart, AI line, the lines for Orb to mark | UI; Legal | done | Report panel by pad, settings after a restart, AI line (9742bb85, e3f6abbe); full screen at start (56de8b10). Orb's marks on the words are owed. Window 4: settings survive a real restart of the built programs (4836f843, 408bb7cd; X-20); SAVE REPORT writes the zip, with Legal's words (9454fe81, 525882c4). Who and park: UI; Legal. |
| A2-8 | The tester guide, one-page sheet and final note | QA, Legal | in progress | Tester guide and sheet written (c8dd139e, 01d413dd, f3f4b1a8); rows and words ruled (RL-321 to 323); AI line names sound and music (RL-325). The tester sheet carries RL-356's three lines and Legal's 'not yet checked' line before play (1fc02300, 022439dd) and the four person-only rows A1 to A4 (257e51d6). Left: the note and guide read by Orb, and the guide by Legal; a report saved from the first testers' package. Who and park: Legal, QA; no park. |
| A2-9 | The friends' sound set | Audio; UI | done | Sound set and menu sounds (7bfbfe6a, 7fe2ed9b). Orb's ten-minute listen is owed. Who and park: Audio; UI. |
| A2-10 | The three unexplained picture faults | Rendering | done | Each of the three faults has a still, a cause and an owner (0b5dd7a6): the sinking feet are fixed; the crater humps are World's flatten switch; the black line is the split divider. QA marks PR-012, PR-027 and PR-048 fixed (7589777d, acba524d), for Orb to confirm in play. A floating cube and slab were the near-line rule leaving a tower's crown (7758769a) and are gone on screen (bec66b2c). Window 5 turned the flatten switch on (ee68d8b3, 295273da; golden 3c6ba52a); PR-049 is QA's and stays open until QA re-reads it. Who and park: Rendering; World. |
| A2-11 | The accessibility checklist and its record | Accessibility | done | Checklist (50b61ddf), first fixes (23d32119), captions (54bda7af); re-marked at 54bda7af (961958bf): 33 pass, 1 fail (C8), 5 missing, 9 unproven, 1 not applicable. Its record on a candidate belongs to job 15. 2 December: re-marked at 8d7dbf54, 50 rows: 38 pass, 3 fail (C8, C13, V5), 2 missing (H7, U4), 4 unproven, 3 not applicable. Legal set the friends' baseline (RL-356, 1cd3e453) and Accessibility signed C13, H7 and U4 as waiting, said before play (0e1dd995); the EP's agreement is to be recorded. C8 and V5 must be on main before a package is cut. Window 4 landed the C8 and V5 fixes (dbf09499, 0949300a). The checklist has not been re-marked since, so the counts above are still the record. 3 December: re-marked at 30f9c097 (a1027f0d): 40 pass, 1 fail (C13), 2 missing (H7, U4), 4 unproven, 3 not applicable; C8 and V5 pass; the EP agrees the friends' package terms. The candidate's own package still needs its marking. Who and park: Accessibility. |
| A2-12 | Legal's gate page current and the candidate's record folder | Legal, EP | done | Gate page's G20 row current to 2 December (1cd3e453); the rest as of 1 December (G4's pattern read RL-328; G20 row level with the checklist 62d2dde1); record folder laid out (docs/legal/runs/next-candidate). 4 December: G20's row moved to waiting only on the candidate's record (1d60d6de). Who and park: Legal, EP. |
| A2-13 | The two-pad checklist run and signed | Controls; Orb and Orb 2 | in progress | Checklist and headless pre-check 39 of 39 (f9cf7911). Not yet run by two people. Who and park: Controls done; Orb and Orb 2 to run; no park. |
| A2-14 | The shot list as one data file | Community, Tools | done | Shot list and first archive entry (86d59e1a, 0e253033); owner, mode and scene added (8e708c52); the shot-list check is in CI (89794311). A shot whose replay no longer plays now has a rule and a check (9df3d1eb, 6262c80b). Who and park: Community, Tools. |
| A2-15 | The candidate: one commit, every gate green, a record for each | EP, Legal, Tools | not started | waits on the jobs above. Tools ran a rehearsal of the candidate steps on d493a7f1, which is not the candidate: 7 gates pass, G4 fails, the rest are blocked with named next steps (dc26466f; its CI runs read, 15d4694c). |
| A2-16 | Orb's line, the upload, the keys, the friends' evening | Orb | not started | After the candidate and Orb's sittings. Who and park: Orb. |

_1 more job of this lane is listed only on the full table (milestone-rows.md); it carries no question for Orb._

### The fight lane (the combat overhaul directive and the reported picture and grab faults)

_Source: docs/ep/proposals/combat-overhaul-directive.md, section 6; qa/known-bugs.md_

| Item | What | Owner | State | Evidence, or what it waits on |
| --- | --- | --- | --- | --- |
| Brief 1 | Grab and charge retune | Game Design, Encounter; Combat reviews | landed, switched off | grab and charges (b0b6eebf). Orb has not judged it. |
| Brief 2 | The beam you can read (a trial) | Encounter; Game Design, VFX, UI, Audio | landed, switched off | the readable beam trial (b0b6eebf), wave 1 parts (31e7813d), balance and follow-ups (23f4848b, c7fe144f, 57ff62df), beams drawn as wide as they hit, the stream felling buildings and carve by tier (54bda7af). The stream joins the trial (QA's six switches). Orb must see it before it is adopted. Since, 7 December: window 8 landed the Beam detail setting, Full or Simple, under the beam trial (b4193da3e). |
| Brief 3 | Which turn ran, then the visible swing and the never-lost camera rules | Encounter, World, Camera | part landed, switched off | the landmark swing (31e7813d), the camera joining a far struggle (23aa0098), chase catches (161fa537), buildings keeping their turn after a swing with the lane gate (3103ce5a, 67cc0803, 07cef573). Camera's a3 never-lost rules are not on main: held for Orb (EP, 2 December). |
| Brief 4 | Ballistic shots, steps 1 to 3 (lands off) | Simulation, Game Design | landed, switched off | ballistic shots (622f7c09), section 10 in wave 1 (31e7813d). |
| Brief 5 | Wind and the flee rules | Simulation, Game Design | landed, switched off | runners and the brink (31e7813d), wind for fleeing (23f4848b), the computer hunting a rival on the brink (f7444032, golden window 3). Window 4 and the brink-close landed (913f3587; f0277833, bc272b9a, ae635612). |
| Brief 6 | The beam as a stream of segments | Simulation, Encounter | landed, switched off | the beam as a bending stream and its carving (23aa0098, f8b0c756 records); the stream joins the beam trial by default (b571893c, window 4). |
| GB-011 | Lakes end in walls of water, with houses under them | World; Rendering, Tools | landed, Orb to confirm | lakes fill only real hollows (89106312). |
| GB-012 | The ground looks too flat in the foreground | Rendering | fixed, Orb to confirm | fore-relief (eeb227bd), seen on Orb's replay (44028ec0). |
| GB-013 | Craters seem split in half | Rendering | fixed, Orb to judge | eeb227bd and 85a301ee; a brown strip remains (c87ee4f2). |
| GB-014 | Destroyed terrain leaves jagged triangles | Rendering | fixed, Orb to confirm | fore-relief (eeb227bd), seen on Orb's replay (44028ec0). |
| GB-015 | The computer spams the grab while the player charges | Encounter; Game Design | open, answered by brief 1 | Confirmed as a pattern by QA's scripted baseline (d0d08177). Closes when brief 1 is judged and Orb has played it. |
| GB-016 | A flat grey slab floating above the city | Rendering | fixed, Orb to confirm | the cube and slab were a tower's crown left by the near-line rule (7758769a); gone on screen (bec66b2c, 70f38921). |
| GB-017 | Pale zigzags on the small planet's near ground | Rendering | open, fix queued | QA (9d5492ac). |

### The look lane (the Look Profile: auras and energy you can shape)

_Source: docs/ep/proposals/look-profile-spec.md, section 9. Orb, 28 Nov: everything is unlocked for the alpha. The spec says the work sits in no milestone, and that stopping after L3 means nothing below it is briefed. EP ruling, 9 December: the lane goes into milestone A4 (ADD-A4-01)._

| Item | What | Owner | State | Evidence, or what it waits on |
| --- | --- | --- | --- | --- |
| L1 | The full catalogue, limits and schemas | VFX, Game Design, Tools | not started | Waits on: Orb keeping L3. |
| L2 | The look carried in a replay | Simulation, VFX, Tools | one piece landed | owner tag on five aura-coloured effects, drawing only (74155a9e). The rest waits on Orb keeping L3. |
| L3 | The trial: one aura | VFX; Animation, Rendering | landed, switched off | look profiles drive a fighter's aura (31e7813d). Orb has not judged it in the game. Since, 7 December: window 8 landed aura trails readable at fight size (8cad649ed); the stand-in's two reads are for Orb's eye (929c43f9, 4408efad). |
| L4 | Shots through the shader; beam colour and pattern from the look | VFX | not started | Waits on: L1. |
| L5 | The Style screen and the saved looks | UI; Rendering, Narrative | not started | Waits on: L3 kept; the preview's beam after L4. |
| L6 | Legal's rows | Legal | not started | Goes with L1. |
| L7 | Default looks for the two fighters; the creative rulebook's first page | Art, Animation | not started | Goes with L1. |
| L8 | A soak of 200 random looks | QA | not started | Waits on: L4. |
| L9 | The beam as one ribbon with the full shader | not named in the spec | after the alpha | Waits on: the segment brief (brief 6). |
| L10 | Lingering trails, shimmer, "Negative" | not named in the spec | after the alpha | Waits on: Orb finding the first version lacking. |
| L11 | The look sent over LAN | not named in the spec | after the alpha | Waits on: LAN reaching players. |
| L12 | Campaign rewards, per-tier overrides, sharing | not named in the spec | after the alpha | Waits on: a campaign, decision 17, Legal. |
| L13 | The cost reading for L3 | Performance | part landed, switched off | the aura's look costs less at High and Low (9c2cce86); none at Medium. A quiet window for the rest. Since, 3 December: s473 landed three more aura steps (ff2f908a, a5d561f8, 17e77697); no Medium reading on main after them is cited here. 3 December, quiet PC on dc7f4253: the aura adds 0.31 ms at High (84f2563a). |
| L14 | Reduced motion and colour-vision settings through the look | Accessibility, VFX | not started | Goes with L4. |
| L15 | The creator's next parts, colours first | Art | after the alpha | Waits on: Art's second body colour. |

### Landed since 25 November

| When | What | Commits |
| --- | --- | --- |
| 25 Nov | The first-alpha package work: testers' words and refusals, upload checks, soak harness, Legal's gate page, the friends' sound set | 2d2153a8, 186aa252, 6f2e3164, 2701e69c, b181b934, 7bfbfe6a |
| 25 Nov night | GW1c, the medium round planet, with its golden and build 0.1.1; records on it | c741c4ec, ac4ba152, 0c87f354 |
| 26 Nov early | Controller and licence lines, menu sounds, tile marks; the split-screen setting; both two-hour soaks pass stability | b46730eb, 34868086, 7fe2ed9b, cbb6a7d0, b784d33c, 7570ccd6 |
| 26 Nov 10:09 | Fix landing: the Play-again pop, craters drawn twice after a second match, the soak memory growth | d605de5a, 7efff59e, fe51f77b, d3de6d8c |
| 26 Nov 17:28 | The small-and-big window: small, medium and big planets offered, with feet, ground and camera work | 85b2b9b2, 4f9ba150, 2a0cbd78, 0e3b7db3, 3db4a4f8 |
| 26 Nov evening | QA's two-hour soaks show the memory growth gone | 68d5b9f3 |
| 27 Nov | Orb's 0.1.1 notes, GB-011, the energy toy, the combat overhaul directive | cca3f716, 70be9487, db612611, 6f5609bc, d6508a28 |
| 28 Nov | Grab, charge and flee rules; 0.1.2 one-command trial build; the Look Profile spec; the game launcher that keeps Orb's data safe; QA's combat baseline and GB-012 to GB-015; the three lanes on this tracker; Art's creative rulebook page 1; QA runners keep their own data folder | 876fe030, d90932b9, b154aea2, a82fdb64, 0f08eb9a, d0d08177, c3d703cb, 4fe64b97, e50fd39e |
| 28 Nov late morning | Launcher and data-folder guard; Tools' clips, notices and Linux reading kit; the three picture faults' fix; owner tag and capsule read; UI's package batch; two-pad checklist and pad return; Legal's tester note and sheet; landmarks; ballistic shots, switched off | ce5eacd0, 10a3f4f2, 8b80b7e1, eeb227bd, 74155a9e, fb9c153a, 9742bb85, e3f6abbe, f9cf7911, 40840515, 3e4d977a, 33980acd, 622f7c09 |
| 29 and 30 Nov | Combat overhaul wave 1, switched off; developer keys off in release builds and Alt-Tab pauses; the lake fix; the accessibility checklist; full screen at start; zoom jumps | b0b6eebf, 31e7813d, 23d32119, 89106312, 50b61ddf, 56de8b10, f13134c8 |
| 30 Nov | Wave 1 balance, the sound batch and first placeholder music, the beam stream, chase catches (all behind switches where the fight changes); the Deck bench kit; the friends' tester guide; the shot list | 23f4848b, c7fe144f, 23aa0098, 161fa537, 02142700, c8dd139e, 86d59e1a |
| 1 Dec | Golden windows 2 and 3; the three picture faults explained; captions; box-turn buildings; the world check in the hello; the Linux counted reading and the match reader | af3c46a8, f7444032, 0b5dd7a6, 54bda7af, e333dce0, 3103ce5a, 70f38921, db3f3c5b, 3c7752c6 |
| 2 Dec | One-press report zip; testers' package refuses extra files; sound proof on both programs; tester sheet lines; accessibility re-mark; LAN card plan and words | c0a81982, e9c6db34, e5826cd8, 1fc02300, 022439dd, 8d7dbf54, 874933b5 |
| 2 Dec | Window 4: building turns and far streets; C8 and V5; report zip; restart check; package refuses extra files; LAN steps; gravity well and spell fade; beam stream; brink-close; crater flatten code (switch off); building-turn and far-street faults re-read closed | 913f3587, f92de631, dbf09499, 0949300a, 9454fe81, 0ab6d5e8, 5ca0debd, 5667569b, b571893c, fbfdd8b7, b0f06caa |
| 3 Dec | Project runs keep their data in a separate dev folder | 0f08eb9a |
| 3 Dec | Snap, well latch, brawl pieces, lob peak, aura steps, ground read, warm-up and inset steps | 13795171, 30102284, e4afb5c7, bb613282, 17e77697, 352ef045, 115bcc1f, 7dc59822 |
| 4 Dec | Medium close setting, escape chase carry, easy computer match, wind rest, brawl enders and sparks, locked-build record, wording and check steps | 2ea73e4f, 52d8da13, c4fd0a3a, 94f59cb9, 655ada2b, 514638f1, 63e088a9, 30da519a |
| 4 Dec | Window 5: package network lock; LAN cards and link; arrival, zip and brawl exit fixes; crater flatten on; blast cost; camera and computer-beam fixes | d46df9b8, 3b488b6a, 8f2b6b25, ee68d8b3, 3c6ba52a, 443a8b71, d9bc1198, 8ed31010 |
| 6 Dec | Window 7 (Medium brink hunt, brink note, records); A-QA-11 older bugs re-checked; A-LEGAL-12 privacy words; Tools' what-changed list; candidate rehearsal; G4 fresh read and collapse bisect | c35adcbe, 33246f2f, dcffd79e, 6c843db1, 2a038fb8, 7ead0e3d, dc26466f, 6e88d660, df3e87a3 |
| 7 Dec | Window 8 (golden 8759ed65): clear opening, bounce cap and launches by power tier, Medium computer-only pace, B-send chase ruling, Beam detail setting, collapse spike fix, Camera 1280x800, aura trails | 6d3f3f712, 4613fe5b1, 4966002fb, d0dde31a9, b4193da3e, 0ef738d7b, b38470f88, 8cad649ed, cfb501229, 77c7f294e |
| 7 Dec | Window 9, all switched off on main: the horde's first size, the planet dials' first slice, Pile-On over the network; CI green | 2b5961254, 6541773fa, d462a819b, 2c8af7532, aba514809, fdc0ed4dc |
| 8 Dec | Window 9b (golden 0db715f4): wear 250, fights open farther from towns, no body left inside the ground, GB-018 refund, camera fixes, feet fix, faster boot step, horde fixes; CI green | c229f07f0, cdee76972, 0f112eaa5, 25552454b, 8824d60fc, c18e074ce, ea1108579, e20a35e05, ec49f7801, a848efd63 |
| 9 Dec | Window 10 (golden ad8cf006): the lower fighter starts hovering level with the other, the shallow band, an air arrival with no dust and an eased camera; the docs with it: Game Design's 9 December rulings and the friends' build switches, the Style screen proposal and VFX's catalogue read; CI to be read by the EP | f91f9c826, 2a6da6ce8, 48971c18b, 36d89e4d0, 6ade096e1, 9dd364b76, f3ba27031, 6a79e695e |
| 9 Dec, later | Window 11 (to 8c330dffc): Tools' export guard, run-time limit and launcher gaps; web parity and the LAN kit export with their own temp folder; Rendering's fair rebake, three contrast knobs (off) and the calm rebuild; the kept target in Pile-On, target spec steps 1 to 3, all switched off (Encounter, Audio, Controls, Animation, Camera); UI's 'No target' and 'New target' words with Legal RL-383; Camera's job 3 queue read; Game Design's 9 December rulings | c0be911de, f0824e807, 83b52b84c, 0cd1f1f2d, 4f1e119bb, b4b2b314d, 56691cac8, b7cb0d99f, f811c9be6, 398241c99, 6fb7d0891, 96fe98cff, 19e1382b0, 1b6c44744, e4e33fd86, 260db9503, 5806fbb96, 8c330dffc |
| 9 Dec, evening | The CI fix (Camera's target frame check now runs in CI), the EP gate's slow-fill feet check at three sizes, Camera's target frame re-read (no extra stretch), UI's target caption check, Tools' second read of the locked-mode clips (22 of 42: 8 pass, 13 fail, 1 over), the stand-in's play page draft | 5bbc5529c, 54056c176, 4ddaafce8, 1471174b9, 8a36c8644, f016a4c0a |
| 9 Dec night to 10 Dec | Tonight's five briefs: the Target tap row and strength setting, the kept_target trial switch and setup, hold to go (off) with its rulings, rows and cue, Camera's frame fix (frame on in the trial build); the full 42-clip read (19 pass, 20 fail, 3 over); Rendering's contrast note; the tap help line (Legal RL-385) | 0c86bc557, 93ec8dcec, b16fc0a3e, 034b781b2, 020c684d0, ff533d29c, d085f899a, 5380dc4e1, 175bbf1f2, 84c7f256f, bf179f558, f4fa342e4 |
| 10 to 11 Dec | The network host fix Orb's co-op test failed on, and Orb's new network build (4007188e); Pile-On bodies' flee and well state and tougher weak enemies; the planet map (off); the Pile-On camera diagnosis and Performance's chase timings; the campaign toy with its names, arc lengths, Legal RL-385 to 391 and Game Design's tuning sheet and rulings | 4007188e1, 6e4c8a93f, a0dbaa3d1, ae0b38aa7, 9ab7c1548, 560c69cc2, f482b5110, fdbc83d90, 0ca12f322, f7cfdb970, 12fb38ace, 4ea48d995, 3fad50274 |
| 11 Dec | The calm Pile-On camera (one player), tougher and fewer enemies, no ring turns from weak enemies, the felling thud, reel poses, the grunt's shrug, the effects speed fix, the planet map's accessibility fixes and Auto, the one-step network build, the network Pile-On check, a faster landmark warm-up; roof sends and fall-flight in, switched off; Game Design's 11 December rulings; QA's Pile-On read. Orb's new build is cf860eea | ce732cecd, 2b5cea6c2, 127b4da39, 27e16eb70, 51729ab49, 01005e31a, f7f7f1871, f3d26a07f, 863fe91c8, 1d6c88cf3, df3b236a9, 20e41ead5, e10bcf70c, bf5b72756, 63e7e4eab, 625fe3b6e, 949df3d55, 7eb402b27, cf860eea8, 6507ba615 |
| 11 Dec, afternoon | Roof sends and fall-flight built through every seat's view, sound, camera and screen (fall-flight off in data and in no build Orb has played; roof sends off on main, on in Orb's build through the trial rows); the flurry rule (on in the data) (a light on a grunt within 12 ticks of the same seat's last light counts half) with its sound, spark and pose; Game Design's roof rulings (cap 10 body-heights, the fold leans down); the roof look passes its look gate; Pile-On trial rows for roof smashes and longer-lasting towns. Orb's build is e3e70894 (roof_send and pack_landing added; no fall-flight) | 80698c38b, 418065042, ae8251095, df65dfb06, c7d8ecec6, 877399502, dfa5b22ea, 154ad6888, 53aec029f, a513e5f25, 1ed126533, 17cf3e0ba, 8a7130473, c86b583f8, c024d342e, b229fb77e, 86768b6d9, 7c6b95941, e9152be4e, 25667c250, e3e708949, cff99880b, e5a027a37, 67aba6dd0, 3d876dbc9, c33e59ab7 |
| 12 to 13 Dec | Enemy flight as a trial row and Medium's lane gap at 125, on in Orb's builds with the press-to-press flurry and rooftop smashes; the calm one-player camera's two fixes; two-player Pile-On brawls from 49.3 to 3.1 percent slow frames at 1280 by 720; player two's plate; every check script runs or has a recorded reason; QA's re-reads; GB-024 and GB-025 opened | 525085a05, 13f875f5f, c67f2e4cd, 20d3911e8, c50ed75ef, c404cde05, a52294c2e, 550a57b50, 50c46fcdc, 3db1460eb, f912cba6d, 5001352b5, f462e5f1e, 5f8168aad, 9173d4ef1, a959d9817, d2df50811, d7d4b2d20, 704f28a5d, 81cd4dded, 3223cf144, e6109a2bc |

## What could move the alpha

The three risks the path names (full list, owners, early signs and guards in risk-register.md):

1. **Main cannot simply be made into the game Orb plays.** Closed on the data count: it reached zero with GW1a.
2. **The Steam Deck says no to something** (a graphics driver, a frame rate under 30, text too small, controls not arriving as a pad). Watch: spike S5 in A1, the first real session in A2.
3. **The fight rework is a class bigger than estimated** (the beam, the signature inputs, the stamina loop and the gravity well all change the same code). Watch: spikes S1 and S2 in A1 and the stop rule at A3's midpoint.

Also watched: the wait for people (two friends, twice), the weekly token limit, one Executive Producer session holding the project's state, and the year-end holidays, which fall inside every range and are not counted.

## Orb's decisions, in the path's numbering

| # | Decision | Needed before | Status | Orb's words |
| --- | --- | --- | --- | --- |
| 1 | Make the 9 November build the default game on main, row by row, before any new feature work | day one of A1 | answered | GO |
| 2 | Default world: a new random planet each quick match (seed shown and saved); one fixed planet for a newcomer's first match and for tests | day one of A1 | accepted | Go with recommendation on all |
| 3 | Globe ground, the crater look without the black fill and the meteor trail become the defaults; the terrain workshop of 9 November is after Alpha | day one of A1 | accepted | Go with recommendation on all |
| 4 | The look reference for every visible change: the 9 November globe build | day one of A1 | accepted | Go with recommendation on all |
| 5 | Flight speed 3500 as the default in every mode | day one of A1 | accepted | Go with recommendation on all |
| 6 | The old hero and villain meters: keep the comeback rule for every fighter, zero the rest now, remove the code after Alpha | day one of A1 | accepted | Go with recommendation on all |
| 7 | Desktop test builds for named testers (Windows, Linux); two friends for a first 30-minute session | A2 can close | answered | GO (two friends now, a spare, two held back; no names in the answer as recorded) |
| 8 | The report channel: a new private server, a tester-only channel, delete on request | A2 can close | answered | I WILL MAKE THE DISCORD SOON (not made yet) |
| 9 | A restricted, key-only itch.io page under the working title, if Legal agrees; Orb does the account, page and upload tool | A2 can close | answered | GO |
| 10 | Licence: all rights reserved through Alpha with a short permission page; public code decided at Beta | A2 can close | answered | GO |
| 11 | How much of the stamina, energy and body loop is in Alpha (the whole loop as shared rules, numbers per fighter in data) | A2's work-ahead starts (asked day one) | accepted | Go with recommendation on all |
| 12 | How much gravity well, and does your stick move only you up close (asked after spike S2's clip) | A2's work-ahead starts (asked day one) | partly | Orb's words: KEEP WORKSHOPPING, PLAYER AGENCY MUST BE RESPECTED. The close fight is decided as B, your stick moves only you (the stand-in's questions, e715c9cc), with Orb's extra weight against "the fight moves". The stop rule (moving the snap to A4) has NO standing yes: it is a question at A3's midpoint. |
| 13 | LAN at Alpha: for Orb and the trusted second player only, Windows only | A2's work-ahead starts (asked day one) | answered | GO |
| 14 | Beam stages and the other "workshop this" items: before or after Alpha (the split) | A2's work-ahead starts (asked day one) | accepted | Go with recommendation on all |
| 15 | The move table's bar for Alpha (the smaller table; the full one at Beta) | A4 starts (asked day one) | answered | FULL TABLE ON BETA, KEEP ITERATING WHAT WE HAVE. |
| 16 | Horde first size; couch 2v2 line-up; a computer partner; the custom planet's dials | A4 starts | partly | GO on the horde's first size (three weak enemies at a time); couch line-up, computer partner and planet dials still open |
| 17 | A transformation: aura only or the body too; a second body colour per fighter in 2v2 | A4 starts | open | (not answered yet) |
| 18 | The campaign at Alpha: none (recorded as X-12) | A5 starts (asked day one) | answered | GO |
| 19 | The frame-rate targets: 60 on Orb's PC; the Deck's confirmed after A2's real reading | A5 (the Deck's default quality) and A6 | direction | KEEP IMPROVING PERFORMANCE ON ALL LEVELS (the targets stay working targets) |
| 20 | A pad that drops out mid-match pauses with a notice; keyboard "works, a pad is recommended" | A5 starts | open | (not answered yet) |
| 21 | Sound: a quiet fight with no music is acceptable; Orb does a ten-minute listening pass at A2 | A5 starts | open | (not answered yet) |
| 22 | Orb marks about 150 lines of tester-facing text; the fighters speak their approved lines; English only | A5 starts | open | (not answered yet) |
| 23 | After the freeze, every new idea waits unless Orb lifts it in as a scope change | A6 | open | (not answered yet) |

## Words used on this page

- **park:** finished work waiting outside main (the project's main line of code) until the Executive Producer lands it.
- **gate:** the Executive Producer's check before anything lands on main: the saved test results plus, for anything you can see, a side-by-side picture against the 9 November build.
- **golden window:** a landing that changes the simulation's fingerprint; the saved reference matches are re-recorded and replays from earlier builds stop verifying. There are four (GW1 to GW4).
- **fingerprint:** a short number the simulation produces from a match; if a change moves it, the game plays differently.
- **switch row:** one on/off setting in the build's switch list; 69 of 87 data rows differ between main and the build Orb played on 9 November (read by tools/preview/switch-diff.mjs; the audit's older count was 72 of 92 switch rows).
- **spike:** a small throwaway trial on a scratch copy that answers "how big is this really?" before anyone commits weeks to it; nothing from a spike lands.
- **row:** one line of the audit's gap register (270 lines); a row is closed when its work is on main with a saved record.
- **X-nn:** an exit criterion, such as X-29; "must pass" means the milestone cannot close without it, "first reading" means a failing number is the expected result this time.

**Status words.** _not started_: no brief has gone out. _briefed_: the director has the brief (or the Executive Producer is doing it). _reported_: the director has reported and the work is parked or the paper written, not yet on main. _landed_: on main, with the commit id shown. A status can be traced to a commit or a report: the Evidence column says which.

## Orb's kept builds: the second copy

The builds, play files, reports and clips Orb keeps are about 2.9 GB in one git-ignored folder on one disk (register row A-TOOLS-09); they are the only copies of what Orb played and the only way back to an earlier build, so a disk fault would lose them. Where the second copy lives: not decided. The recommendation is a second drive first, copied by one command after each play session; Orb has not yet said where the second copy should live. Last copy made: none yet. (Row A-TOOLS-09, Tools' row; this paragraph is updated when Orb answers and each time a copy is made.)

# The milestones

## A1. Main is the game Orb plays

**Goal.** A fresh copy of the repository, with one command, makes the Windows and Linux desktop builds of the game Orb played on 9 November; that build opens on a list of modes with a fighter pick and can be quit with the pad; and the biggest unknowns in the fight have each been tried small.

**Why here.** 69 of 87 data rows differ between main and the build Orb plays (the audit counted 72 of 92 switch rows), and 14,805 paths were uncommitted. Until this closes, every test describes a different game from the one being judged, so nothing later starts landing.

**What Orb can play.** The first desktop build of their own game: a Windows program that opens on the left-panel menus, on the round planet, with the pad as Orb plays it and flight at 3500. The start menu lists the modes that exist today, lets each player pick a fighter, and has a Quit row.

**Size (the path's estimate).** 55M (the sprint adds about 12M for the planet, terrain, destruction and clipping scope); 2 to 4 weeks. **Rows:** 77: 12 not started, 5 briefed, 12 reported, 48 landed.

**Golden window.** GW1 "Main is the game" (12 rows: A-AI-05, A-AI-10, A-CODE-01, A-COMBAT-05, A-COMBAT-11, A-COMBAT-14, A-CONTROLS-02, A-CONTROLS-04, A-ENERGY-04, A-ENERGY-05, A-MODES-07, A-WORLD-01). GW1a: the golden record is made first on the kept 9 November build's own data as the target; the switch groups land one owner at a time (pad, computer opponent, match-ending rules, round planet, camera, look, sound sets, left-panel menus), each with its own gate run and side-by-side; A-CODE-01 closes when main reproduces the target bit for bit. GW1b, straight after: the riders (backburnered meters set to zero, the two stray-beam fixes, the computer's perfect-block fix, flight 3500), then one re-record. GW1c, after GW1b: the planet scope Orb added (five sizes, terrain step 2, destruction, clipping), its own window. A-NET-05 (the build id in a replay) lands before the window.

**Directors active.** Tools & Pipeline, Simulation & Engine, Encounter Systems, World & Environment, Rendering, Camera, Controls & Game Feel, UI & UX, Audio, Game Design, Combat & Choreography (spike S4), QA & Balance, Performance & Platform, Netcode (the replay's build id), Legal, Production Operations, the Executive Producer

**Exit lines**

| Line | Kind | What passes |
| --- | --- | --- |
| X-29 | must pass | One command and one CI run make the Windows and Linux builds from a commit, the solo game included; the build shows a version number; a changelog entry is written. |
| X-33 | must pass | The change-control rule and the ideas log exist and the playbook points to them; there is one backlog; the working tree is committed or deliberately ignored. |
| X-27 | first held here | A replay carries its build id; a replay from another build is refused with a plain message. |
| Golden record | must pass | A golden record exists for the configuration Orb plays and the gates run with the switches as shipped (A-CODE-02); the 92-row switch table is reduced to rows that still describe a choice. |
| X-17 | first reading | Beams started by any input other than the right stick or RT + B, counted on Orb's saved play files and the scripted set. The aim is 0; the count is built here and must pass from A2. |
| X-05 | first reading | The mode smoke suite exists and has run solo and two players on one PC on Windows and Linux, from the menu, with a pad alone, to a result, a rematch and a quit. |
| X-23, X-26, X-06 | first readings | A frame record and loading times for the desktop build on Orb's PC; win rates at Easy, Medium and Hard for a scripted player on Orb's scheme, on the build's own packed data. |
| Measuring tools | first (failing) readings | The tools for X-03 (move coverage), X-04, X-13 and X-16 exist and have each produced a first reading; the 1280 by 800 screen sweep exists and has produced stills of every menu. |
| Planet scope (GW1c) | must pass | Five sizes selectable, each generates and plays; small, medium and big drawn and measured (tiny and huge per Orb's open answer); feet within 8 units of the drawn ground; the step 2 re-cut landed. Source: docs/ep/sprints/A1-sprint.md. |
| Spikes S1 to S5 | one page each | Each ends in one page: what was tried, what it cost, the size class now believed, and the question for Orb if there is one. S1 beam, S2 gravity well, S3 horde, S4 move table, S5 Linux picture. |

**Decisions still open that this milestone needs**

_None open that this milestone needs._

**Rows by owner**

| Owner | Rows | Not started | Briefed | Reported | Landed |
| --- | --- | --- | --- | --- | --- |
| audio-music | 1 | 0 | 0 | 0 | 1 |
| camera | 1 | 0 | 0 | 0 | 1 |
| combat-choreography | 1 | 0 | 0 | 0 | 1 |
| controls-feel | 2 | 0 | 0 | 1 | 1 |
| encounter-systems | 6 | 0 | 1 | 0 | 5 |
| ep | 16 | 11 | 1 | 3 | 1 |
| game-design | 3 | 0 | 0 | 0 | 3 |
| legal-ip | 1 | 0 | 0 | 0 | 1 |
| orb | 2 | 0 | 0 | 0 | 2 |
| performance-platform | 3 | 1 | 0 | 1 | 1 |
| production-ops | 3 | 0 | 0 | 0 | 3 |
| qa-balance | 9 | 0 | 0 | 6 | 3 |
| rendering-techart | 3 | 0 | 1 | 0 | 2 |
| simulation-engine | 4 | 0 | 0 | 0 | 4 |
| tools-pipeline | 13 | 0 | 2 | 1 | 10 |
| ui-ux | 8 | 0 | 0 | 0 | 8 |
| world-environment | 1 | 0 | 0 | 0 | 1 |

**audio-music** (1)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-AUDIO-01 | On main five sound sets are off, so a build made plainly from main has no beam, knock-out, launch, struggle or… | S |  | landed | c0eb9918 — Sound sets and the range fix. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |

**camera** (1)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-CAMERA-01 | The camera Orb played (swing, peak launch shot, launch director, close brawl, readable size, 70/30 share,… | S |  | landed | d83c38dd — Also 8ab87d98, b77a59c2, 89e7c1a7. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |

**combat-choreography** (1)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-COMBAT-14 | The mixed string's switch reads 'on' in the played build but no game code reads its data file; the feature comes from… | S | GW1 | landed | e77ad69a — Combat GW1a rows. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |

**controls-feel** (2)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-CONTROLS-02 | The pad as the owner plays it is not the default in data: eleven input switches are off on main and on in both played… | M | GW1 | landed | 7d232b6f — Pad group and pins. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-CONTROLS-06 | No moveset coverage probe exists: the nearest tool presses each input alone for 90 ticks and its saved result is from a… | M |  | reported | ff078f12 (parked, gated) — parked and gated, waiting for its window (EP status 1, 2026-11-14) |

**encounter-systems** (6)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-AI-05 | Main's computer-opponent data is not the played build's: Easy's pace matching, the beam pacing against a human, and the… | S | GW1 | landed | c3507bfc — Director rows. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-AI-10 | The fix for Orb's remark that the computer perfect-blocks charged attacks too easily is parked and not on main: its… | S | GW1 | landed | 8006fe3d — Landed 8006fe3d (X-06): the computer now answers a held charge by repetition and Medium charge-only falls from 100% to 45%. Pushed (0d21624b and later). The difficulty bands stay not met on scripts, waiting for human play, for Easy charge and Medium kit. |
| A-AI-13 (nice) | The parked one-versus-many work was last rebuilt on 2026-10-16 and applies by exact-text patches; whether it still… | S |  | briefed | wave 1 brief (docs/ep/sprints/A1-sprint.md) |
| A-COMBAT-05 | A released stick beam that cannot start waits up to 90 ticks and then fires into whatever the player is doing; open… | S | GW1 | landed | 89eca66d — Stray beams; also f12dbace, 7b119859, 2dd33c0d. GW1b landed (7b69eafc..b624340a); mapping confirmed by the EP, 2026-11-22 (gw1b-row-mapping-draft.md). |
| A-COMBAT-11 | RT + B stays a signature for as long as the fighter is not channelling, not for 12 ticks, because the rule reads state… | S | GW1 | landed | 89eca66d — The second stray-beam fix, in the same park. GW1b landed (7b69eafc..b624340a); mapping confirmed by the EP, 2026-11-22 (gw1b-row-mapping-draft.md). |
| A-MODES-07 | On main the rules that end a match as the last played build did (knockout only by a finishing move, wear for an idle… | S | GW1 | landed | c3507bfc — Match-end check and ending rows. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |

**ep** (16)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-ANIM-06 | The animation runtime, its tools and its data (render/anim, data/anim) are on no director's owns line; Animation owns… | S |  | not started |  |
| A-CODE-01 | Main does not hold the game Orb plays: 72 of the 92 build switch rows differ between main and Orb's solo build, so a… | L | GW1 | landed | 9254c968 — Closes: golden equals the target, switch-diff 0 of 5 data rows. Proof in 490e610d; last pins b0e20f9a. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-PROCESS-02 | There is no single backlog: open work sits in the corrective plan, the EP's messages and per-machine memory notes,… | S |  | reported | EP row; Production Ops draft in docs/production/backlog-draft.md — Partial draft: the register and the corrective plan are in; it waits on the EP's owed list, QA's bug list and the parked-folders list. The EP owns and commits it. |
| A-PROCESS-03 | The working tree carries 14,805 uncommitted paths, including run records, parked work, the terrain plan and three QA… | M |  | briefed | EP's own, under way (docs/ep/sprints/A1-sprint.md) — Tools' group landed in 191e5e30; one owner's group at a time, screened before each push. |
| A-PROCESS-06 | The P0 to P5 roadmap in CLAUDE.md no longer describes the project: no phase gate result is on record, P3 and P4 name… | S |  | not started |  |
| A-PROCESS-07 | The corrective plan of 2026-11-07 has not been kept: 13 of 27 rows have no closing entry, 8 items have neither a commit… | S |  | not started |  |
| A-PROCESS-08 | No weekly token record exists: the EP has no clean figures for the last three weeks, so milestone lengths in weeks can… | S |  | reported | EP row; Production Ops draft in docs/production/token-record.md |
| A-PROCESS-09 | The /sprint-plan and /sprint loop is installed but has never run, and its input, the audit's path-to-Alpha page, does… | S |  | not started |  |
| A-PROCESS-10 | The project's running state depends on one EP session: four commands hard-code its session id, and its handover notes… | S |  | not started |  |
| A-PROCESS-11 | CLAUDE.md and ADR 0005 still tell every session the project is on a Pro plan with no workflows, against Orb's standing… | S |  | not started |  |
| A-PROCESS-13 | The director roster has no Alpha mapping and carries stale parts: charters list backburnered duties, one charter's… | S |  | not started |  |
| A-PROCESS-14 | The commands the sprint loop replaces are still live: /crunch is tracked with its 2026-11-01 priorities, /overnight is… | S |  | not started |  |
| A-PROCESS-15 | The standup command does not read CI first, although the corrective plan's CD-20 asks for that step in both the… | S |  | not started |  |
| A-PROCESS-16 | 'Done' exists only as one general rule; no page lists each Alpha feature with its own done test, and the exit criteria… | S |  | reported | EP row; Production Ops draft in docs/production/done-tests.md |
| A-RENDER-07 | No record ties a visible landing to its side-by-side: landings arrive as batches, the gate records of the last five… | S |  | not started |  |
| A-RENDER-11 | The look gate's reference build is still d3f1ca0e of 2026-10-15, which predates the globe ground and everything Orb… | S |  | not started |  |

**game-design** (3)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-COMBAT-15 | Six of Orb's 'workshop this' combat items have no decision: beam stages, the timed swat, the catch, what RT held does,… | S |  | landed | 970d15a6 — The six workshop items placed (Game Design). The EP confirms the row closes. |
| A-CONTROLS-04 | The flight speed the owner preferred (3500) exists only as a slider on the private browser page; the data's default is… | S | GW1 | landed | 701cf676 — Flight 3,500 and launch travel 1.5 in data/fight/power.json (Simulation's grant-data-gw1b.patch). GW1b landed (7b69eafc..b624340a); mapping confirmed by the EP, 2026-11-22 (gw1b-row-mapping-draft.md). |
| A-ENERGY-02 | No single written page states the model: it is spread over six design pages, the oldest still a proposal that disagrees… | S |  | landed | 970d15a6 — The model page (Game Design). The EP confirms the row closes. |

**legal-ip** (1)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-LEGAL-09 | Whether a restricted, key-only itch.io page may go up before the title search is not confirmed anywhere: Legal's own… | S |  | landed | ae01d434 — Legal's ruling on the itch.io page under the working title, on conditions (in RL-261 to RL-266). |

**orb** (2)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-LEGAL-10 | The owner's one-line licence choice is not on record, so the build says the licence is not chosen yet and no plain… | S |  | landed | ae01d434 — Legal's permission page and contributor note (ae01d434) plus Orb's licence "GO" in vision.md; closed on the EP's word, 2026-11-13. |
| A-WORLD-14 | No default world is decided: Orb's solo copy opens on planet 7 through a shortcut's page word, LAN fixes planet 7, and… | S |  | landed | 8d157e9a — Orb accepted decision 2 ("Go with recommendation on all", vision.md, 8d157e9a); closed on the EP's word. The default itself lands with A-WORLD-01 in GW1. |

**performance-platform** (3)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-PERF-04 | Nothing about frame rate, loading or memory has been measured on the build Orb last played, and no windowed native… | S |  | not started | wave 2, from Saturday 14 Nov |
| A-PERF-06 | No loading time is on file for the desktop game with menus, the tile ground and generated planets; the last native… | S |  | reported | 231957c03 — Performance's quiet window on 77c7f294e puts the desktop game's start at 11 to 15 s to the menu (docs/perf/quiet-window-2026-12-07.md, 231957c03). Marked reported on the EP's ruling, 9 December. The faster boot step (e20a35e05, 12.4 s to 2.7 s headless) landed after that reading. |
| A-PERF-07 | Memory has never been measured on a desktop build, and growth over time is marked not measured, so the soak's 10%… | S |  | landed | 68d5b9f3 — Desktop memory and its growth over two hours are measured and saved on both platforms (Windows 15.5 MiB an hour against 130 before). From git, 28 Nov. |

**production-ops** (3)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-PROCESS-01 | No written change-control rule for the feature freeze and no ideas log exist, and the EP's playbook points to neither. | S |  | landed | 3fe3d13e — change-control.md and ideas-log.md landed in 3fe3d13e. Logging and pricing are in force; the post-freeze half waits on Orb's decision 23 (asked at A6). |
| A-PROCESS-04 | The risk register is the starting set of 2026-09-28, never updated, and lists none of the risks that have since… | S |  | landed | 3fe3d13e — risk-register.md rewritten, landed in 3fe3d13e. |
| A-PROCESS-05 | There is no milestone tracker or live roadmap, and the Production Operations director who owns them has no commit in… | S |  | landed | 3fe3d13e — milestones.md, milestone-rows.md, status.json and tools/ landed in 3fe3d13e. |

**qa-balance** (9)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-AI-03 | Medium and Hard have no win-rate record for Orb's scheme on any build since 2026-11-01; the only figures on a design… | S |  | reported | 471d1d4d — Medium and Hard win rates on Orb's scheme (docs/qa/readings/x06-*.md); the bands for Easy charge and Medium kit stay not met on scripts, waiting for human play. (EP and the stand-in's exit-status page, 2026-11-23) |
| A-AI-04 | No win rate has been measured on the played build's own packed data: every record was made on a scratch tree with… | S |  | reported | 471d1d4d — Win rates on the played build's own data (a-code-02-shipped-batch.md and the X-06 readings). (EP and the stand-in's exit-status page, 2026-11-23) |
| A-AI-11 | Forty matches a cell cannot tell neighbouring bands apart (about 15 points either way), and the drop the EP flagged,… | S |  | reported | 471d1d4d — Cell size for telling neighbouring bands apart (X-06 final read, 15 cells). (EP and the stand-in's exit-status page, 2026-11-23) |
| A-COMBAT-08 | No tool measures X-03 (move coverage), X-04 (forms reached), X-13 (the pillars in one match) or X-16 (beam escape), and… | M |  | reported | 471d1d4d — Measuring tools: X-13 match checklist, X-16 sidestep, X-17 beam sources have first readings (docs/qa/readings/); not all readings meet their lines. (EP and the stand-in's exit-status page, 2026-11-23) |
| A-QA-03 | The bug list holds 1 of the 52 problems Orb reported in play from 2026-11-01 to 2026-11-09, and its newest entry is… | S |  | landed | 471d1d4d — The bug list holds Orb's 52 reported problems (docs/qa/readings/a-qa-03-bug-list.md); meets its own words. (EP and the stand-in's exit-status page, 2026-11-23) |
| A-QA-04 | Balance between the two fighters is not measured on the build Orb plays: the last full reading (48.9%, in band) is from… | M |  | reported | 471d1d4d — Balance between the two fighters read on the played build (docs/qa/readings/a-qa-04-balance.md). (EP and the stand-in's exit-status page, 2026-11-23) |
| A-QA-07 | The bug list has no severity field (it has a release horizon and a closing step), and its title still names the… | S |  | landed | 471d1d4d — Status and severity fields on the bug list (same reading); meets its own words. (EP and the stand-in's exit-status page, 2026-11-23) |
| A-QA-09 | The scripted player that matches Orb's scheme lives in Tools' gauntlet, plays 40 matches in slot 0 only, and fired no… | S |  | landed | 471d1d4d — The scripted player on Orb's scheme (qa/godot/orbs_player.gd); meets its own words. (EP and the stand-in's exit-status page, 2026-11-23) |
| A-SAVES-01 | No record on file shows a replay saved by the baseline build verifying to its last tick on that build, and the first… | S |  | reported | 471d1d4d — Replay-verify reading (docs/qa/readings/a-saves-01-replay-verify.md). (EP and the stand-in's exit-status page, 2026-11-23) |

**rendering-techart** (3)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-PERF-08 | The game sets no window: there is no display section in the project file and no fullscreen, resolution, vertical-sync… | S |  | briefed | wave 1 brief (docs/ep/sprints/A1-sprint.md) |
| A-RENDER-01 | The look Orb plays (globe ground, crater look, meteor trail, the swing camera that rides with it) is switched on only… | M |  | landed | ae41bc06 — Globe ground default; VFX fc0c0a12 (meteor default). GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-RENDER-04 | (see the full table) | M |  | landed | ae41bc06 — Crater look default. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |

**simulation-engine** (4)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-CODE-02 | The golden record and five gates are valid only with the switches off, so the configuration Orb plays has no golden… | M |  | landed | 490e610d — Target golden, gates shipped, the GW1a frame. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-ENERGY-04 | The "one energy model" is off in the data on main and in both played builds, and is on in Orb's build only through a… | S | GW1 | landed | 490e610d — Energy on; pins e4666d82, f733d704, 88b51569. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-ENERGY-05 | The backburnered hero and villain meters, hiding and ambush, and signature variants by biome still act in every match:… | M | GW1 | landed | ab813cef — Meters zero; also cf17c9f6 and the gw1b-energy set 701cf676, a28b3c0c, b099e7fb. GW1b landed (7b69eafc..b624340a); mapping confirmed by the EP, 2026-11-22 (gw1b-row-mapping-draft.md). |
| A-NET-05 | A replay carries a hash of its data, its format and its input version but no build id, so a replay from a build with… | S |  | landed | f068b697 — Landed with B1 (f068b697..f70afd08); the EP's "parked" was stale (EP, 2026-11-20). The stand-in notes no saved record of the refusal (a replay from another build is refused with a plain message) yet; kept landed pending the EP's word. |

**tools-pipeline** (13)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-CODE-03 | Orb's solo build carries code that is not on main: the preview patches a scratch copy of the main scene to add the… | M |  | landed | 9254c968 — Planet entry and probe. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-CODE-04 | CI runs 116 of the 262 check and test scripts: none of the input, audio or UI checks, one of 26 camera tests, 5 of 65… | L |  | landed | f391fec4 — Landed f391fec4, but 55 check scripts are unreviewed (stand-in's exit-status page, 2026-11-23); kept landed pending the EP's word. |
| A-ENERGY-06 | The tool X-15 names does not measure X-15: the two-fighter ratchet counts four spellings of "exactly two fighters" and… | S |  | landed | f391fec4 — A-TOOLS-09: the backup plan is landed; where the second copy lives is still Orb's answer. |
| A-LEGAL-02 | No desktop package for an outside tester can be made today: the build workflow needs a recorded approval file that does… | M |  | briefed | wave 1 brief (docs/ep/sprints/A1-sprint.md) |
| A-MODES-08 | No mode smoke suite exists: the one smoke check drives the browser build by clicking fixed screen points and failed… | M |  | landed | e5618ab3 — Mode smoke suite; earlier park e702e058. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-TOOLS-01 | No one command or CI run makes the Windows and Linux desktop builds of the game as Orb plays it, the solo game… | L |  | reported | CI run 43589936940 (owner-private, green, 53 steps, Linux hash matches); local one-command build db4f85a2, proof d3d5bd66 (local) — CI part met (EP status 3, Sat 14 Nov 03:50). Not closed: the first desktop build is still to be compared by stills on the same replay, Windows then Linux (A1 build step 6). |
| A-TOOLS-07 | A build carries a commit and a date but no version number, the Windows program's version fields are empty, no changelog… | S |  | briefed | wave 1 brief (docs/ep/sprints/A1-sprint.md) |
| A-TOOLS-08 | The Godot check job's time swings from about 35 to 62 minutes on unchanged game code against a 75-minute limit, and the… | S |  | landed | 047d4037 — Also f391fec4 (EP status 1). |
| A-TOOLS-09 | The owner's builds, play files, reports and clips sit in one git-ignored folder of about 2.9 GB on one disk, with no… | S |  | landed | f391fec4 — Landed f391fec4 (plan, docs/tools/backup.md). Second copy: Orb named a new folder on their E: drive on 14 November, 00:30 (docs/ep/vision.md, "Backups and the night"), and the EP ran backup-kept.mjs into E:Claude ModzMeridian backups that night: 20,409 files (1,436 MB) copied and verified whole. So the earlier "place still open, no copy made" is out of date. Not on record: any copy since, or whether that folder still holds the builds Orb has played since 14 November (the folder was 2.9 GB on 13 November). The EP asks Tools to say. Refreshed 2026-12-09: the EP copied 4,055 new files (343.9 MB) to the E: folder and a verify read all 24,464 files with 0 problems (the copy is whole). |
| A-TOOLS-10 | The playbook's build-verification rule cites a script that is not in the repository and a tool name that matches no… | S |  | landed | 047d4037 — Also f391fec4 (EP status 1). |
| A-TOOLS-13 | No CI job ever starts a Windows build: every job runs on Linux, and the desktop workflow reads the Windows program's… | S |  | landed | dce749fc — The Windows job (windows-local) landed in dce749fc, fixes 5bf9ff46 and 575bf093; third dispatch green (run 44898139674): the Windows build's bench hash equals Linux's (cc3a8b1d073bf222). Record: docs/tools/runs/d168a518/windows-local-dispatch-1.md. Earlier: 047d4037, f391fec4 (EP, 2026-11-21). |
| A-TOOLS-15 | Corrective item CD-21 (stop silent passes: 'grandfathered', 'report only' and 'CHECK' lines that print as exceptions in… | S |  | landed | f391fec4 — A-TOOLS-09: the backup plan is landed; where the second copy lives is still Orb's answer. |
| A-UI-02 | On main, and so in any plain desktop build, the one-press report and 'Save this match' save nothing: the hook that… | M |  | landed | 9254c968 — Report hook; the re-cut 5963d224 is a park commit. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |

**ui-ux** (8)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-MODES-01 | The start menu has no list of modes: its rows are one or two players, each player's device, the computer's level, five… | M |  | landed | e5618ab3 — UI A1 menus (start flow). GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-MODES-06 | There is no fighter select: a match's fighters default to the first two ids of the roster file, so player one is always… | M |  | landed | e5618ab3 — UI A1 menus (fighter pick). GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-MODES-11 | With a pad alone a player can go back to the menu but cannot close the game: the pause and match-over lists have no… | S |  | landed | e5618ab3 — UI A1 menus (Quit row). GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-MODES-15 | The Rail menu the owner picked is switched off on main and on only in the played build, so a candidate built from main… | S |  | landed | e5618ab3 — Rail by default. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-UI-01 | With the Rail menus on (as in the build Orb played), the pause menu's slide-in is timed on a HUD clock that the game… | S |  | landed | e5618ab3 — Pause clock. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-UI-04 | Making the Rail the default is unfinished: its switch is off on main, three older HUD checks fail with it on, Tools'… | M |  | landed | e5618ab3 — Rail by default. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-UI-06 | The start menu's d-pad behaves unevenly, as Orb reported: Up from the top row jumps to Start while Down from the bottom… | S |  | landed | e5618ab3 — Menu fixes (d-pad). GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). |
| A-UI-09 | X-22 cannot be measured today: there is no still of any screen at 1280 by 800 and no tool that sweeps every screen at… | S |  | landed | ed1591cb — UI's screen sweep, docs/ui/runs/09e2de07/screen-sweep/: all 24 menu states measured on the landed menus, smallest text 14 px, nothing cut off at 1280x800, 5 menu stills kept; stills with fighters held back by the rule. 09e2de07 is the run folder; the landing commit id follows in the EP's next push (EP, 2026-11-21). The landing commit is ed1591cb (exit-status page, 2026-11-23). |

**world-environment** (1)

| Row | What it is | Size | Window | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| A-WORLD-01 | On main the round planet is not the game's world: a match with no planet setup key plays the old hand-made arena, the… | M | GW1 | landed | 3aaac98c — The flip: the round planet is the world every match starts on. Also df0e5942, 2917d4e4, aef24cf1, 139a4613, 37ac9a46, 991af282, d43cc312. GW1b landed (7b69eafc..b624340a); mapping confirmed by the EP, 2026-11-22 (gw1b-row-mapping-draft.md). |

**Added since the path, outside the register** (5 items; they have no register row, so they are listed apart and not counted in the 77 rows above). They belong to window GW1c; each shows its own state.

| Item | Owner | What | Status | Evidence | Where it came from |
| --- | --- | --- | --- | --- | --- |
| ADD-A1-01 | world-environment | Selectable planet sizes (Orb counts A1 with small, medium and big): each generates, plays and holds the shipped quality on Orb's PC, and its frame cost is read in a quiet window. | reported | ac4ba152 (medium, GW1c); 85b2b9b2 and 3db4a4f8 (small, medium and big offered, 26 Nov); a clear opening on every size (touchClear on) landed in window 8 (4613fe5b1); window 9b opens fights 2400 to 3100 from the nearest town (0f112eaa5); window 10 (f91f9c826, golden ad8cf006, on main 6a79e695e) starts the lower fighter hovering level with the other, so every opening is in the middle band (Game Design's ruling C, docs/design/rulings-2026-12-08.md), with the air arrival (animation 6ade096e1, no dust or rubble 36d89e4d0, camera 9dd364b76) and World's shallow band (2a6da6ce8) | Orb, 2026-11-13 night (ideas-log ID-22) |
| ADD-A1-02 | world-environment | Terrain (World, with Camera): terrain step 2 (globe-step2) re-cut so Camera's chase check passes, then the path's terrain rows. | not started | planned in docs/ep/sprints/A1-sprint.md | Orb, 2026-11-13 night (ideas-log ID-22) |
| ADD-A1-03 | world-environment | Destruction (World, with VFX): craters and trenches drawn where you stand, and buildings breaking at every tier without the rebound Orb saw. | reported | 5263c1a6 (plan); GW1b riders 088264b3 (wall cone) and 78081692 (bounce count) | Orb, 2026-11-13 night (ideas-log ID-22) |
| ADD-A1-04 | rendering-techart | Clipping (Rendering, with Animation): fighters' feet meet the drawn ground, and no fighter sinks into a crater or a building. | reported | ff02e386 (clipping); e7d544ea (foot slice, GW1a); the clipping re-cut, feet 1.0%; window 9b: a body's own column keeps its lift (ea1108579), and feet_check --size=big --split passes on that tree (0 of 1628 samples over; docs/rendering/runs/406ce591/w9b-feet-fix). The check now fills tiles on the steady clock (fdc18fbce), so whether a player can still see the earlier sunk stretch on a big planet is Rendering's to say; 8 December, Rendering: the sunk stretch is not gone. A slow machine shows the foot 26 to 29 units off the drawn ground (41 of 105 samples over 8); a machine that keeps up shows 8 to 11 units, in a wet dent the coarse tiles cannot follow (docs/rendering/runs/fdc0ed4d/tile-fill-boot/readings.txt, section 1). Window 10 (6a79e695e) did not carry Rendering's fair rebake; it landed in window 11 (4f1e119bb, main 8c330dffc): ground rebakes part by part in fair order, so a mark near the fight shows in a frame or two (replaces the held feet-first patch). Whether the sunk stretch is gone on a slow machine is Rendering's to read and not yet reported, so the row stays reported. The EP gate now runs feet_check on the slow fill at all three sizes, each with its own time limit (54056c176); no result is recorded yet. Still open: the wet dent (waits on World's dry-or-flood question) and the wet dent (waits on World's dry-or-flood question) | Orb, 2026-11-13 night (ideas-log ID-22) |
| ADD-A1-05 | encounter-systems | Launch rebound bug (Encounter Systems, with World): a fighter that bounces off something in the background must not ricochet on an unrealistic path. Done test: no launch rebound leaves a structure or terrain at an angle or speed the contact cannot explain, read over seeded launches, plus Orb's eye at A1. | reported | 088264b3 (wall cone), 78081692 (bounce count); window 8 landed the bounce cap by power tier (4966002fb), launches scaled by tier (d0dde31a9) and no chase catch on a B send until the body is down (cfb501229) | Orb, 2026-11-14 (ideas-log ID-24) |

## A2. Safe to hand out; two real Steam Decks have run it

**Goal.** Every gate on the "before an outside tester plays" list is green on a commit, and two friends have each installed that build from the real restricted itch.io page with a key and a full draft of the tester guide, played 30 minutes with the Deck's own controls, run the one-press bench and sent back two files.

**Why here.** The Deck is the largest unknown the team cannot study alone: no Linux build has drawn a picture on real hardware and the frame rate is a guess. Learning it with four milestones left costs far less than learning it with one.

**What Orb can play.** The same game as A1 (no rule changes, so A1 replays still play), now as the package a tester would get: a notice before play, the AI disclosure on the first screen, a report that saves from the pad on any PC, and a crash file if the game dies. Orb also does the ten-minute listening pass.

**Size (the path's estimate).** 34M (includes a 6M fix reserve for what the first tester round finds); 2 to 4 (the top of the range is the wait for Orb's account actions and two friends' evenings) weeks. **Rows:** 41: 5 not started, 1 briefed, 19 reported, 16 landed.

**Golden window.** none. No rule changes: a replay saved on the A1 build still plays on A2's.

**Directors active.** Camera, Rendering and VFX, Legal, Accessibility & Localization, Tools & Pipeline, Performance & Platform, UI & UX, Controls & Game Feel, Audio, QA & Balance, Community & Marketing. Working ahead for A3 behind switches: Encounter Systems, Simulation & Engine, Game Design, Netcode.

**Exit lines**

| Line | Kind | What passes |
| --- | --- | --- |
| X-02 | must pass | The list of gates exists and each has a saved record under docs/*/runs/<sha>/ for this commit, including the measurements on the globe ground that every played build uses. |
| X-28 | must pass | A forced crash on Windows and on Linux leaves a file, and the report folder picks it up. |
| X-21 | must pass | One press saves a report under 10 MB with nothing sent automatically; the file has been checked for account names and file paths; the code read finds nothing that sends data. (On the Deck, by the friend's file.) |
| X-17 | must pass | No beam started by anything other than the allowed inputs, on the saved play files and the scripted set. |
| X-18, X-19 | waiting on Orb (2) | Changed 21 Dec: each of the two friends' sheets, says how long install took and where they got stuck. |
| X-24, X-26 | waiting on Orb (2) | Changed 21 Dec: a frame record and loading times from the friends' real machines. The Deck reading waits. |
| X-30, X-31 | must pass as a rehearsal | A dummy build is pushed to a restricted itch.io page on a Windows and a Linux channel, a key is claimed, an update is applied and the previous version is restored in one step; then the A2 build goes up, and A3's and A4's builds reach the two friends as updates. |
| X-25 | first reading | A two-hour soak on Windows and on Linux in CI, with memory growth recorded. |
| X-07, X-20 | must pass | A pad unplugged mid-match pauses with a plain notice and the two-pad checklist is signed; settings survive a real restart on Windows and Linux. |
| X-34 | started | The shot list is one data file; the render job has produced the first archive entry from the A1 and A2 builds. |
| Three picture faults | each explained | Fighters sinking into the ground, three humps in a crater and the black diagonal line each have a still, a cause and an owner, or a written "cannot reproduce" with the replay used. |

**Decisions still open that this milestone needs**

- **12.** How much gravity well, and does your stick move only you up close (asked after spike S2's clip) (needed before A2's work-ahead starts (asked day one)) — partly: Orb's words: KEEP WORKSHOPPING, PLAYER AGENCY MUST BE RESPECTED. The close fight is decided as B, your stick moves only you (the stand-in's questions, e715c9cc), with Orb's extra weight against "the fight moves". The stop rule (moving the snap to A4) has NO standing yes: it is a question at A3's midpoint.

**Rows by owner** (status in brackets once past "not started"; the full table has each row's text)

- **accessibility-localization** (1): A-ACCESS-01 [reported]
- **audio-music** (2): A-AUDIO-03 [reported], A-AUDIO-04 [reported]
- **camera** (1): A-CAMERA-03 [landed]
- **controls-feel** (2): A-CONTROLS-03 [landed], A-CONTROLS-07
- **ep** (1): A-ACCESS-04 [reported]
- **legal-ip** (4): A-LEGAL-03 [landed], A-LEGAL-05 [reported], A-LEGAL-12 [landed], A-TOOLS-06 [landed]
- **orb** (1): A-LEGAL-07
- **performance-platform** (3): A-CONTROLS-08 [reported], A-PERF-01, A-PERF-03 [reported]
- **qa-balance** (2): A-QA-02 [landed], A-QA-11 [landed]
- **rendering-techart** (4): A-PERF-05 [briefed], A-RENDER-02 [landed], A-RENDER-03 [reported], A-RENDER-08 [landed]
- **tools-pipeline** (9): A-LEGAL-06 [reported], A-MARKET-01 [landed], A-MARKET-02 [reported], A-MARKET-03 [reported], A-MARKET-07 [reported], A-TOOLS-02 [reported], A-TOOLS-03 [reported], A-TOOLS-04 [landed], A-TOOLS-05 [reported]
- **ui-ux** (5): A-ACCESS-02 [reported], A-LEGAL-13 [reported], A-TEXT-01, A-UI-07 [landed], A-UI-10 [reported]

_6 more rows of this milestone are listed only on the full table (milestone-rows.md); they carry no question for Orb._

**Added since the path, outside the register** (22 items; they have no register row, so they are listed apart and not counted in the 41 rows above). They are A2 briefs from 9 to 13 December; each shows its own state.

| Item | Owner | What | Status | Evidence | Where it came from |
| --- | --- | --- | --- | --- | --- |
| ADD-A2-01 | encounter-systems | Target spec step 5, the hold to go: holding the press 10 ticks flies the body to the target (with no target, the hold takes the enemy you were turned to face). | landed | 020c684d0 | EP, 9 December ~20:40 |
| ADD-A2-02 | controls | Target spec step 4: the four target actions under their own names (the D-pad the first binding), and the tap strength setting. | briefed | 93ec8dcec (part: the tap strength setting) | EP, 9 December ~20:40 |
| ADD-A2-03 | ui | The tap strength row on the settings screen, for Controls' tap strength setting. | landed | 0c86bc557 | EP, 9 December ~20:40 |
| ADD-A2-04 | tools | The remaining 20 locked-mode clips of job 3's second read, and the switch-on build set (the build for Orb's first play with the kept target on). | landed | 175bbf1f2 | EP, 9 December ~20:40 |
| ADD-A2-05 | camera | The inputs-drawn pair: clips Orb judges draw the button and tap, mash or hold at the bottom (clips show inputs). | landed | 5380dc4e1 | EP, 9 December ~20:40 |
| ADD-A2-06 | camera | Pile-On calm camera: frame you and one focus enemy, with the view no longer churning. | landed | 2b5cea6c2 | EP sprint brief, 10 to 11 December |
| ADD-A2-07 | encounter-systems | Pile-On waves: fewer bodies in each wave, shaped into a building run (Game Design's change 2, docs/design/pile-on-tuning.md). | landed | 127b4da39 | EP sprint brief, 10 to 11 December |
| ADD-A2-08 | ui | The planet map: a small globe with your flight, the swinging ring, a second player and cities, with an Off, Small, Medium, Large setting. | landed | f482b5110 | EP sprint brief, 10 to 11 December |
| ADD-A2-09 | performance-platform | Shell-scan: stop the effects walking every building every 10 ticks in Pile-On. | landed | 863fe91c8 | EP sprint brief, 10 to 11 December |
| ADD-A2-10 | netcode | The Pile-On trial row for the network trial setup. | landed | 20e41ead5 | EP sprint brief, 10 to 11 December |
| ADD-A2-11 | tools | A --lan mode for the build command, so Orb's network build is made in one step. | landed | df3b236a9 | EP sprint brief, 10 to 11 December |
| ADD-A2-12 | stand-in | Campaign toy: a clickable globe with generated episode cards and stories of 1 to 4 episodes. | landed | 12fb38ace | EP sprint brief, 10 to 11 December |
| ADD-A2-13 | narrative | Seeded place names for generated planets, with their schema and the Clock Tower caption. | landed | 4ea48d995 | EP sprint brief, 10 to 11 December |
| ADD-A2-14 | narrative; game-design | Campaign arc lengths of one to four episodes: what each needs and how rewards grow. | landed | 0bef25fd7 | EP sprint brief, 10 to 11 December |
| ADD-A2-15 | world-environment | Roof sends: a felled Pile-On body is sent down through house roofs, with the landing set by the sender's tier and a start by a settlement. | reported | c024d342e, 418065042, 7c6b95941 (built in every part; switch off on main; on in Orb's build e3e70894 through the Pile-On trial rows) | EP brief, 11 December |
| ADD-A2-16 | simulation | Fall-flight: a felled Pile-On body flies on in one of two flight slots per seat while its place refills. | reported | 877399502, dfa5b22ea (wired at the fall; flight.enabled is false in data/fight/horde.json; in no build Orb has played) | EP brief, 11 December |
| ADD-A2-17 | encounter-systems | GB-019: heavies empty the field, since a launched enemy keeps its place until it lands. | reported | 877399502 (the wiring), 949df3d55 (the ruling) | EP brief, 11 December |
| ADD-A2-18 | encounter-systems; animation | GB-020: light mashing wins in Pile-On. | landed | f3d26a07f | EP brief, 11 December |
| ADD-A2-19 | qa | GB-021: body lost alone is 46%, one point over the band, and the kept target costs about 8 points. | landed | c67f2e4cd | EP brief, 11 December |
| ADD-A2-20 | game-design | GB-022: a speedster falls to two mediums. | landed | 949df3d55 | EP brief, 11 December |
| ADD-A2-21 | ui | The mode list shows six of its eight rows as "Coming" on main. | briefed | ui/data/modes.json (six rows with state "coming") | EP, 13 December; the stand-in's second cut (docs/ep/proposals/alpha-from-orbs-chair.md) |
| ADD-A2-22 | camera | The calm camera for two players. Orb: "serious overhauls made to the camera system to accommodate multi-fighting". | briefed | 3223cf144; docs/camera/pending/calm-two/ (parked) | Orb, 10 December (docs/ep/vision.md) |

## NP. The next pre-alpha playable (Orb's list of 20 December) — the milestone the project is in

**Goal.** Orb and a friend play online or over LAN with the features Orb listed, working well.

**Why here.** Orb set it after playing: "I want it working well, no rush, just make sure the next pre-alpha playable has these features".

**What Orb can play.** The next private build, with Orb 2 and Orb's friend.

**Size (the path's estimate).** not sized; no date (Orb: no rush) weeks. **Rows:** 0: 0 not started, 0 briefed, 0 reported, 0 landed.

**Golden window.** none. Order: Game Design's ruling first (items 3 to 7), and Netcode's options page (item 1). Already in flight beside it: walls, world generation and the see-through work.

**Directors active.** Netcode, UI, Game Design, Combat, Encounter, Simulation, Animation, Controls, VFX, World, Performance, Tools, Legal, QA; Production Operations keeps the plan.

**Exit lines**

| Line | Kind | What passes |
| --- | --- | --- |
| NP-01 | must pass | QA: two PCs on different home networks play a full Pile-On; LAN still hosts and joins; neither game drifts from the other. Waits on: Netcode's options page (server or not, and any cost, which is Orb's to approve); Legal. |
| NP-02 | must pass | QA: each player sets an aura before hosting or joining, sees the other's in the match, and finds it saved after a restart. Waits on: NP-01 for the online half. |
| NP-03 | must pass | QA: the host picks a number and the run ends after exactly that many waves; the joiner sees the same number. Waits on: Game Design's ruling. |
| NP-04 | must pass | QA: presses to fell an enemy and the length of a run sit inside Game Design's new numbers. Waits on: Game Design's ruling. |
| NP-05 | must pass | QA: a downed or falling enemy takes more hits, can be knocked about and then slammed down. Waits on: Game Design's ruling; walls in flight (ADD-A3-03). |
| NP-06 | must pass | QA: over many scripted hits, no enemy struck in the air drops straight down. Waits on: Game Design's ruling; walls in flight. |
| NP-07 | must pass | QA: both players fire beams and charge-up attacks in Pile-On on a pad, and they hit the enemies. Waits on: Game Design's ruling. |
| NP-08 | must pass | QA: host and join a big planet: both reach the match, and the wait is timed. Waits on: World and Performance; the world-generation work in flight. |
| NP-Q1 | must pass | QA's smoke pass on the built copy finds nothing that stops play. |
| NP-Q2 | must pass | Every visible change has passed its look gate (side by side with the reference). |
| NP-Q3 | must pass | Orb and Orb 2 play a full run over the LAN and one online, and call it good. Before the friend gets it: every row of docs/legal/friend-copy-checklist.md. |

**Decisions still open that this milestone needs**

_None open that this milestone needs._

**Added since the path, outside the register** (20 items; they have no register row, so they are listed apart and not counted in the 0 rows above). Each shows its own state.

| Item | Owner | What | Status | Evidence | Where it came from |
| --- | --- | --- | --- | --- | --- |
| ADD-NP-01 | netcode; legal, tools, performance | Online hosted multiplayer, and hosting over LAN. Orb also asks: "Would it be prudent to have a separate dedicated server application to run?" | landed | a37b0e39f (online by short codes, on main; never played between two homes) | Orb, 20 December (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-02 | ui; vfx, stand-in, netcode | Both players customise their aura before hosting or joining, and it is saved for later. | landed | a37b0e39f (in Orb's copy 790c2477) | Orb, 20 December (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-03 | game-design; ui, encounter, netcode | The host sets the number of Pile-On waves. | landed | a37b0e39f (in Orb's copy 790c2477) | Orb, 20 December (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-04 | game-design; combat, encounter, qa | Tougher enemies. | landed | ff7ef3276 (tougher enemies: on in Orb's copy 790c2477, switched off on main) | Orb, 20 December (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-05 | game-design; combat, encounter, simulation, animation | Keep pummelling a downed or falling enemy. Orb: "I wanted to pinball them around and combo them before slamming them into the ground". | landed | ff7ef3276 (juggle and slam: on in Orb's copy 790c2477, switched off on main) | Orb, 20 December (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-06 | game-design; combat, encounter, simulation, animation | Reliable launches. Orb: "at least always have a trajectory derived from the impact of the player's attacks". | landed | ff7ef3276 (knockback: on in Orb's copy 790c2477, switched off on main) | Orb, 20 December (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-07 | game-design; controls, combat, encounter, vfx | Beams and charge-up attacks working in Pile-On. | landed | ff7ef3276 (charge-ups and beams: on in Orb's copy 790c2477, switched off on main) | Orb, 20 December (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-08 | netcode; world, performance | Hosting a big planet hung at "getting ready" for both players; a small planet worked. | landed | a37b0e39f (no more hang, in Orb's copy); c9c32c7d3 (the several-second freeze, after that copy) | Orb, 20 December (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-09 | world; netcode | Building fixes (flat, in the sea, repeats, ice and peaks, start time) and rubble heaps kept as planet records. | landed | 9b7183f7f (in Orb's copy) | Orb, 20 December, widened list (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-10 | rendering | Rubble colour and the layers in craters. | landed | 9b7183f7f (in Orb's copy) | Orb, 20 December, widened list (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-11 | rendering; vfx | See-through buildings and the collapse. | landed | 9b7183f7f (in Orb's copy) | Orb, 20 December, widened list (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-12 | rendering; encounter | Fallen pictures hanging or sunk after a course turn (item 15), with the arc. | landed | 9b7183f7f (fallen fighters lie where they land); not yet seen by Orb | Orb, 20 December, widened list (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-13 | simulation; encounter, world, netcode, tools | The walls stack: buildings collide (ADR 0015). Also ADD-A3-03. | landed | b7049e901, bb8f21a64, 544b89802 (switched off on main, not in Orb's copy) | Orb, 20 December, widened list (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-14 | controls; ui, netcode | Stick clicks for targets, the D-pad taunts and Up, and Escape retired. | landed | a37b0e39f (target clicks, Escape retired); D-pad Up is ADD-NP-19 | Orb, 20 December, widened list (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-15 | vfx; ui | The aura card (with NP-02). | landed | a37b0e39f (in Orb's copy) | Orb, 20 December, widened list (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-16 | tools; netcode, legal | A copy for a second platform and its checklist. | briefed | friend copy contents on main (78a50b228); no copy sent, no run on a real Mac | Orb, 20 December, widened list (docs/ep/reviews/orb-lan-playtest-2026-12-20.md) |
| ADD-NP-17 | UI, Camera | The partner's big moments in a small picture-in-picture. | landed | a37b0e39f, a800b0ca1 (switched off, not in Orb's copy); shelved by Orb, 21 December | docs/ep/reviews/orb-lan-playtest-2026-12-20.md |
| ADD-NP-18 | Simulation, World, Encounter | A hard-hit fighter goes through buildings or bounces off them. | landed | 9c82b0495 (bodies meet buildings with walls off, a trial row); bb8f21a64, 446c403a7 | docs/ep/vision.md, 20 December |
| ADD-NP-19 | Controls, Camera | D-pad Up swings the ring to the partner or locks it. | briefed | after the next copy (Orb, 21 December; docs/ep/week-plan-2026-12-22.md) | docs/ep/vision.md, 19 December |
| ADD-NP-20 | World, UI | The planet preview's choices go into the game. | not started | waits on Orb looking at the preview | docs/ep/vision.md, 20 December |

## A3. The fight's new rules, and LAN inside the game

**Goal.** In one normal match a player aims a beam with the stick and the other dodges it by moving off its line, both signatures fire from Orb's inputs, stamina, energy and body work as one loop, the pull into a close fight exists, and a second PC joins from a Host or Join row instead of a folder of shortcuts.

**Why here.** These are the blockers with the widest reach: the move table, transformations, the computer's play and every balance band sit on these rules. They share one golden window so the fingerprint moves once, and they are attacked early so that a beam rework or gravity well twice its class is known in week 5, not week 10.

**What Orb can play.** The first build with new rules to press. Solo and two players on one PC as before; LAN 1v1 with the second PC started from the menu, with rematch and back to menu.

**Size (the path's estimate).** 53M; 3 to 5 (the milestone most likely to overrun) weeks. **Rows:** 27: 21 not started, 0 briefed, 3 reported, 3 landed.

**Golden window.** GW2 "The fight's rules" (11 rows: A-COMBAT-01, A-COMBAT-02, A-COMBAT-03, A-CONTROLS-05, A-ENERGY-01, A-ENERGY-03, A-ENERGY-10, A-WORLD-03, A-WORLD-04, A-WORLD-07, A-WORLD-10). The terrain rows ride in this window because World and Rendering are free while the fight teams work. Stop rule: if the gravity well's first cut is not playable at A3's midpoint, A3 ships its size and zones only and the snap moves to GW3, without holding the beam or the stamina loop.

**Directors active.** Encounter Systems, Simulation & Engine, Game Design, Controls & Game Feel, World & Environment, Rendering, Camera, VFX, UI & UX, Netcode, QA & Balance, Legal (the LAN ruling), Performance & Platform. Working ahead for A4: Combat & Choreography (move table), Game Design (horde page).

**Exit lines**

| Line | Kind | What passes |
| --- | --- | --- |
| X-16 | dropped 21 Dec | No side-step tactic (ADR 0014). A beam-struggle test, if wanted, waits on Orb. |
| X-17 | must pass | Changed 21 Dec: beams fire only from the right stick, for the player and the computer. |
| X-15 | must pass (resized) | One page states the model; every energy, stamina and body number is data per fighter; the count of fighter-specific code in those systems is read here and must be zero from A4; no health bar; a still set shows health, energy and readiness can be read from the fighter at speed. |
| X-13 | partial, must pass | Changed 21 Dec: a lap, each stance, a beam, the stick-held signature, a launch, a body through or off a building, a crater, a building damaged, bystanders scattering. The gravity well is open. |
| X-14 | first reading | The crater-width ratio between the top and base tier, and the skid trench growing with tier. Must pass at A4. |
| X-08 (LAN 1v1) | must pass | Two Windows PCs: five full matches with no state mismatch; rematch and leave work. Added 21 Dec: the same online between two homes (proposed line N-1). |
| X-05 | partial, must pass | The mode smoke suite passes for solo, two on one PC and LAN 1v1 on Windows, and for solo and two on one PC on Linux. |
| X-03 | reading only | The count of unanswered presses on this build, down from 30%. |
| Gate list re-run | must pass | The gates on A2's list are re-run on this commit, because the new beam changes what is on screen. |

**Decisions still open that this milestone needs**

- **16.** Horde first size; couch 2v2 line-up; a computer partner; the custom planet's dials (needed before A4 starts) — partly: GO on the horde's first size (three weak enemies at a time); couch line-up, computer partner and planet dials still open
- **17.** A transformation: aura only or the body too; a second body colour per fighter in 2v2 (needed before A4 starts) — open

**Rows by owner** (status in brackets once past "not started"; the full table has each row's text)

- **camera** (1): A-CAMERA-05
- **controls-feel** (1): A-COMBAT-07
- **encounter-systems** (4): A-AI-07 [reported], A-COMBAT-01, A-COMBAT-02, A-CONTROLS-05
- **game-design** (1): A-ENERGY-01
- **legal-ip** (1): A-LEGAL-04
- **netcode-online** (8): A-MODES-04, A-MODES-05 [landed], A-MODES-10, A-NET-01, A-NET-02 [landed], A-NET-03, A-NET-04 [landed], A-PERF-02
- **simulation-engine** (3): A-COMBAT-03, A-ENERGY-03, A-ENERGY-10
- **ui-ux** (2): A-ENERGY-07, A-ENERGY-08
- **vfx** (1): A-RENDER-13
- **world-environment** (5): A-WORLD-03, A-WORLD-04, A-WORLD-06 [reported], A-WORLD-07, A-WORLD-10 [reported]

**Added since the path, outside the register** (6 items; they have no register row, so they are listed apart and not counted in the 27 rows above). Each shows its own state.

| Item | Owner | What | Status | Evidence | Where it came from |
| --- | --- | --- | --- | --- | --- |
| ADD-A3-01 | game-design | Heavy charges too easy to interrupt. Orb: "charging up a heavy or a right stick attack was way too easy to interrupt. these interruptions need rebalancing so spacing and timing becomes more important." Built for B and on in Orb's builds since 30 November; the right stick's half open; not yet judged by Orb. | reported | docs/design/rulings-2026-12-13.md section 1; qa/known-bugs.md PR-006 | Orb, 27 November (docs/ep/vision.md) |
| ADD-A3-02 | controls; encounter | Choosing your target from the sticks. Orb: "perhaps clicking the right or left sticks could cycle through targeting enemies, or target the nearest enemy, or toggle auto targeting, or all three". | not started | docs/ep/vision.md (Orb, 18 December) | Orb, 18 December |
| ADD-A3-03 | simulation; encounter, netcode | Buildings collide. Orb: "I WANT BUILDINGS TO HAVE COLLISIONS." | briefed | docs/design/rulings-2026-12-19.md (ADR 0015); parked work under docs/*/pending/ | Orb, 19 December (docs/ep/vision.md) |
| ADD-A3-04 | Game Design, Combat | Beam struggles re-cut: straight, head-on and dramatic. | reported | 418dc2825 (design; nothing built). Waits on Orb's pick on the clash toy | docs/ep/vision.md, 21 December |
| ADD-A3-05 | Game Design | A pass over game speed. | not started |  | docs/ep/vision.md, 21 December |
| ADD-A3-06 | World, Encounter, Rendering | A planet with a history and ground that breaks like it; the throw first. | briefed | docs/ep/week-plan-2026-12-22.md (parts parked, off) | docs/ep/vision.md, 21 December |

## A4. Horde, teams, your own planet, the whole fighter

**Goal.** All eight modes less the campaign can be started from the menu with a pad, played to a result, rematched and left; each fighter has a complete move table at the Alpha's bar and two forms beyond base.

**Why here.** This is where the game gets its breadth. The move table is the last big item on the critical path, so it starts as soon as the signature inputs are fixed.

**What Orb can play.** Horde for one or two players; couch 2v2 and 2v2 alone with a computer partner; LAN 2v2; a planet set up from a seed and three dials; every held-button row doing its own thing.

**Size (the path's estimate).** 57M (about 10M less with the smaller versions proposed); 2 to 3 weeks. **Rows:** 19: 16 not started, 2 briefed, 1 reported, 0 landed.

**Golden window.** GW3 "Many bodies and the full fighter" (10 rows: A-AI-01, A-AI-06, A-AI-08, A-AI-09, A-CODE-05, A-COMBAT-04, A-COMBAT-06, A-COMBAT-12, A-MODES-02, A-WORLD-02). The last window that takes rule changes. After it closes, an idea that changes a rule waits for after Alpha.

**Directors active.** Game Design, Encounter Systems, Combat & Choreography, Simulation & Engine, Rendering, Camera, World & Environment, Controls & Game Feel, Art, Animation, Netcode, UI & UX, QA & Balance, Tools & Pipeline.

**Exit lines**

| Line | Kind | What passes |
| --- | --- | --- |
| X-05 | must pass | The smoke suite starts, finishes, rematches and leaves every mode Alpha ships (LAN on Windows; on Linux by the two-program check in CI). |
| X-02 | must pass | On this commit before the build reaches a friend, with a clip of the largest horde wave added to the standard clip set. |
| X-10 | frame record must pass | Changed 21 Dec: Pile-On with waves set by the host, tougher enemies, every air hit launching, juggle and slam, charge-ups and beams. |
| X-09 | waiting on Orb (1) | The supported line-ups are written down and each one is played from the menu; couch 2v2 waits. |
| X-08 (LAN 2v2) | waiting on Orb (1) | Five full matches, both forms of 2v2, on two real PCs. |
| X-04 | must pass | A scripted match reaches each form for each fighter; one still per form; a blow in flight when a transformation starts is handled the written way. |
| X-03 | must pass (the Alpha's bar) | The pad-driven coverage probe finds no cell without an outcome, and no duplicate inside the rows the bar names. |
| X-13, X-14 | must pass | All the pillars in one scripted match; the crater and trench ratios. |
| X-11 | must pass | Changed 21 Dec: the same seed and host choices give the same planet on every platform and on both ends of a network match. |
| X-15 (third fighter) | must pass (resized) | The count of places in the code that name exactly two fighters is recorded, cannot rise, and is zero in the energy, stamina, body and forms systems. |

**Decisions still open that this milestone needs**

- **20.** A pad that drops out mid-match pauses with a notice; keyboard "works, a pad is recommended" (needed before A5 starts) — open
- **21.** Sound: a quiet fight with no music is acceptable; Orb does a ten-minute listening pass at A2 (needed before A5 starts) — open
- **22.** Orb marks about 150 lines of tester-facing text; the fighters speak their approved lines; English only (needed before A5 starts) — open

**Rows by owner** (status in brackets once past "not started"; the full table has each row's text)

- **animation** (1): A-ANIM-03
- **art** (2): A-ANIM-01, A-ANIM-02
- **combat-choreography** (1): A-COMBAT-04
- **controls-feel** (1): A-CONTROLS-01
- **encounter-systems** (4): A-AI-01 [reported], A-AI-06, A-AI-08, A-AI-09
- **game-design** (2): A-COMBAT-06, A-MODES-02 [briefed]
- **netcode-online** (1): A-NET-06
- **qa-balance** (1): A-QA-06
- **rendering-techart** (2): A-MODES-03, A-MODES-09
- **simulation-engine** (2): A-CODE-05, A-COMBAT-12
- **world-environment** (2): A-WORLD-02 [briefed], A-WORLD-09

**Added since the path, outside the register** (3 items; they have no register row, so they are listed apart and not counted in the 19 rows above). Each shows its own state.

| Item | Owner | What | Status | Evidence | Where it came from |
| --- | --- | --- | --- | --- | --- |
| ADD-A4-01 | stand-in leads; VFX, UI | The look lane: aura and energy you shape in the game. A Style screen with the energy toy's aura controls for both fighters, everything unlocked, kept between sessions, and the beam taking the look's colour and pattern. The character creator stays a toy through the alpha. | not started | docs/ep/proposals/alpha-from-orbs-chair.md (section 3); docs/ep/proposals/look-profile-spec.md section 9 (items L1 to L8, L14 in the look lane); the stand-in's page is docs/ep/proposals/style-screen-alpha.md (second cut e369c248c, with VFX's read, docs/vfx/style-catalogue-read.md, fc3425ef0), a proposal only | EP ruling, 9 December (the look lane goes into A4); Orb, 27 and 28 November: all unlocked for the alpha |
| ADD-A4-02 | camera; ui | The picture-in-picture strip. Orb: "a thin, wide strip-shaped cut-in PiP at the edge of the screen when a knockback happens, or a voice line occurs", low priority. | not started | docs/ep/proposals/pile-on-feel.md (a plan only) | Orb, 10 December (docs/ep/vision.md) |
| ADD-A4-03 | Game Design, Encounter | Co-op attacks (the beam at a flying enemy first; the rest after alpha, by the stand-in's guess). | reported | 027601121 (design; nothing built) | docs/ep/vision.md, 21 December |

## A5. A newcomer on a Deck, alone; the last numbers settle

**Goal.** Someone who has never seen the game installs it from the itch.io page with a key, reads the notice, picks a mode, a fighter and a planet, plays, rematches, changes a setting that is still there next time, and sends a report, with only the tester guide and the Deck's own controls. The last tuning of numbers lands at the end, so the candidate that follows is frozen.

**Why here.** The risky halves of the newcomer's path were proven at A2. What is left is words, stills and one picture-quality picker, best written once the menus stop changing at A4.

**What Orb can play.** The dress rehearsal: Orb installs on the second PC from the real itch.io page with a real key, following the guide and nothing else.

**Size (the path's estimate).** 16M; 1.5 to 3 weeks. **Rows:** 16: 16 not started, 0 briefed, 0 reported, 0 landed.

**Golden window.** GW4 "Numbers only" (3 rows: A-AI-02, A-QA-05, A-QA-08). At the end of the milestone. Data values only; no rule may change in this window. If a rule has to change it is priced as a scope change. At least three read-and-adjust rounds, each an overnight batch.

**Directors active.** QA & Balance, UI & UX, Rendering, Audio, Tools & Pipeline, Legal, Narrative & Fighter Identity, Community & Marketing, Performance & Platform, Game Design, Encounter Systems.

**Exit lines**

| Line | Kind | What passes |
| --- | --- | --- |
| X-02 | must pass | On this commit before the build goes on a channel a friend holds a key to. |
| X-18, X-19 | must pass as a rehearsal | Install and first match from the guide alone, by Orb and the trusted second player; the real pass is at A6. |
| X-22 | must pass | The 1280 by 800 sweep finds no clipped or overlapping text and nothing under 9 px; 12 px is the aim. |
| X-20 | must pass | Settings survive a restart, quality level included. |
| X-21, X-32 | must pass | Legal's sign-off row for each paper a tester meets; privacy words the same in the package, the game and the note. |
| X-11 | must pass | The planet fingerprint matches between Windows and Linux in CI. |
| X-12 | closed | No campaign at alpha (Orb, 13 November). |
| X-31 | must pass | The A5 build is on the itch.io page on both channels and has been updated once and rolled back once. |
| X-34 | must pass | The shot list has rendered from A1 to A5 and the five sets sit side by side. |
| X-06 | must pass | Win-rate bands at each difficulty for a scripted player on Orb's scheme, with enough matches per cell to tell neighbouring bands apart; the balance between the two fighters re-read in the same window. |

**Decisions still open that this milestone needs**

_None open that this milestone needs._

**Rows by owner** (status in brackets once past "not started"; the full table has each row's text)

- **audio-music** (1): A-AUDIO-02
- **community-marketing** (1): A-MARKET-08
- **game-design** (2): A-AI-02, A-QA-05
- **legal-ip** (1): A-TEXT-04
- **qa-balance** (2): A-QA-01, A-QA-08
- **rendering-techart** (3): A-RENDER-05, A-RENDER-06, A-WORLD-05
- **tools-pipeline** (3): A-MARKET-05, A-MARKET-06, A-SAVES-08
- **ui-ux** (3): A-TEXT-03, A-UI-05, A-UI-08

## A6. The Alpha candidate, frozen

**Goal.** One commit passes every criterion from X-01 to X-34, two friends complete the checklist, and the feature freeze begins.

**Why here.** Nothing new is built here: this milestone is verification and people. After A6 passes, a new idea goes in the ideas log or comes to Orb as a scope change.

**What Orb can play.** The candidate, exactly as the testers get it.

**Size (the path's estimate).** 13M (about 5M of checks and an 8M fix reserve); 2.5 to 5, set by people: two friends' time and one round of fixes weeks. **Rows:** 0: 0 not started, 0 briefed, 0 reported, 0 landed.

**Golden window.** none. Rules and numbers are frozen from the end of A5. A fix that would change the fingerprint sends the candidate back to A5's window, and that is said out loud.

**Directors active.** QA & Balance, Game Design, Encounter Systems, Performance & Platform, Tools & Pipeline, Legal and Accessibility (the gate re-read), Production Operations (the freeze).

**Exit lines**

| Line | Kind | What passes |
| --- | --- | --- |
| X-01, X-35 (proposed) | waiting on Orb (2) | Changed 21 Dec: the two named friends return signed checklists; no open bug of the top severity. |
| X-02 | must pass | Every gate green, records saved for this commit. |
| X-06 | must pass | Win-rate bands at each difficulty (Easy 60 to 80%, Medium 35 to 55%, Hard 10 to 30%), plus team and horde bands. |
| X-23, X-24, X-26 | must pass | 60 frames a second held on Orb's PC with no frame over 50 ms outside loading; the agreed Deck figure held, from a tester's bench file; loading under 15 s on Orb's PC and 30 s on the Deck. |
| X-25 | must pass | Two hours of computer against computer on Windows and Linux (and one friend's machine) with no crash, hang or script error and memory growth under 10%. |
| X-27 to X-34 | re-read | Re-read on the candidate; for X-27 a replay saved by the Linux build verifies on the Windows build; X-33: the freeze is recorded; X-34: the candidate's shots are in the archive. |
| X-03, X-04, X-05, X-13, X-14, X-16, X-17 | re-run | Re-run on the candidate's commit, because the numbers moved at the end of A5. |

**Decisions still open that this milestone needs**

- **23.** After the freeze, every new idea waits unless Orb lifts it in as a scope change (needed before A6) — open

**Rows.** None: no register row closes here. The milestone is verification and people.

---
_Source files: 03-gap-register.json and 04-milestone-rows.json in docs/ep/alpha/audit-2026-11-13/, status.json and tools/ here. The full table, every row of every milestone with what each needs, is milestone-rows.md. Method and the checks run: runs/ (the newest folder)._
