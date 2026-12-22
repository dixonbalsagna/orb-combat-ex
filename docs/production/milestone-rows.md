# Milestone rows: the full table

_Built from status.json for 2026-12-22 by tools/build-tracker.mjs, with every row of milestones A1 to A6 (180 rows). This is the Executive Producer's table; milestones.md is the page for Orb and leaves out the rows marked †, which carry no question for Orb. Status words: not started, briefed, reported, landed (a landed row shows its commit). "Needs" lists the rows this row waits for. "Window" is the golden window the row lands in. Size: S about 0.25M tokens, M about 1.2M, L about 4M, XL about 8M (the register's classes)._

## The path to the alpha now: three lanes

Dated 11 December (first written Friday 4 December), from git (main 4f0566b6; s473, s475b, s476, s477, windows 6 to 11 landed since, to e6109a2bc) and the pages its commits name. "Switched off" means in main behind a switch that only a trial build turns on. A park is finished work waiting outside main. "Not seen" means no commit or park was found, not that no work exists. Package jobs: 10 done, 4 in progress, 2 not started. The combat directive's section 6 is on main behind trial switches (grab_charge, beam_trial, ballistic_shots, flee_rules, beam_segments), except Camera's a3 never-lost rules, held for Orb (EP, 2 December; ballistic shots 622f7c09).

### The package lane (A2: a safe package in two friends' hands)

_Source: docs/ep/reviews/A2-sprint.md_

| Item | What | Owner | State | Evidence, or what it waits on |
| --- | --- | --- | --- | --- |
| A2-1 | Land the medium planet (GW1c) and take the five records on it | EP; Tools, Simulation, Camera | done | GW1c landed, build 0.1.1 (ac4ba152); all five records seen (0c87f354, c741c4ec; Camera's chase record 9ebfb9c7, taken on e3050aa0, not the landing commit). That record had one chain row failing with switches on; chase-keep-up fixed it (161fa537: 258 checks pass with switches on, docs/camera/runs/chase-keep-up-cam). Golden windows 2 and 3 have landed on top (af3c46a8, f7444032). Who and park: EP; Tools, Simulation, Camera. |
| A2-2 | Camera's picture window: safeguards, door fixes, the split-sooner switch | Camera; Rendering | done | Split setting, safeguards, door fixes (0e3b7db3, fbf33d4c); zoom jumps (f13134c8). Orb has not said which split they want. Who and park: Camera; Rendering. |
| A2-3 † | The tester-safety readings (gates G4, G5, G21) | Tools; Camera, VFX, Rendering; Legal | in progress | No passing reading; the longest job. Pass line restated (RL-318). The reduced-mode baseline reads 4 pass, 18 fail of 22 clips (e8a6cd2c). One whole match on the Linux program, drawn by software at 1280 by 800, reads 4 / 5.5 / 4.5 in locked Reduce mode, over the limits; it is not a G21 record (db3f3c5b, 3c783a0f); its worst stretch is traced (f35baaa5, 130cc30d). A pattern read is added to G4 and per-pixel counting kept; the smooth-motion set-aside is not adopted (2b52e5a4, 06e6f371). A saved match can now be read in the web build (3c7752c6). Tone, night-floor, near-sink, cap-every and crater-bowl trials adopted nothing (b3fb9f54, 6922dd4b, f6b78443, 9ae87f2f, 1c9ff07f). 2 December: a by-hand job records the exported Linux program's own computer match on a hidden display in locked Reduce mode (a358d76d, b059dfb1; first record f2eff4fb, 0e3db33d). It keeps a record only, no frame or clip; it is not a flash reading and not G21's record. Window 4 is on main (golden 913f3587), so the picture a reading sees has changed. Tools' first cut of a G4 plan reads 14 of 22 clips on 704a169f, with 27 of 28 over-limit stretches driven by the camera (b22dfc09). Not a passing reading. Legal, 3 December (RL-358, d634db1a): a candidate with Reduce flashing locked on is read for G4 in that mode alone, 42 locked-mode clips rather than 84; any other candidate is read in both modes, outright, on the same limits. After s473, all 42 locked-mode clips are read: 15 pass, 27 are over (3c814812); still red. The release check's one-mode record for a locked build is on main (63e088a9). Window 5 (s476) changed the picture and the fights, so the 15 pass / 27 over count describes the picture before it. Who and park: Tools; Camera, VFX, Rendering, Legal; no park. 6 December: a fresh read of the 42 locked-mode clips on d493a7f1 (window 6): 24 pass, 14 fail, 4 over (6e88d660); still red. Tools bisected the collapse step to the window 5 landing, a match change and not a camera fault (df3e87a3, c73c0cc1). 9 December: Tools' read on 86d0af0cb (b2f45a591) and a second read on 5bbc5529c (8a36c8644): 22 of 42 locked-mode clips read, 8 pass, 13 fail, 1 over; 6 newly pass, none newly fail; the other 20 were not read (stopped for Orb's LAN test), so it is not a sample and G4 cannot be called on it; not like for like, since the golden moved with window 10. Camera's queue read finds no lever that passes (5806fbb96) and its target frame re-read adds no stretch (4ddaafce8). Still red. 10 December: all 42 locked-mode clips read on 8a36c8644: 19 pass, 20 fail, 3 over (175bbf1f2); window 10's higher start makes 39 of them new fights. The fair rebake, not the calm rebuild, moved the transform clip's reading, 3.5 to 4, failing either way (84c7f256f; Rendering's note bf179f558). Still red. Waiting on Orb's co-op test: Rendering's A-on transform capture and knob A. |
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

## A1. Main is the game Orb plays — 77 rows

**audio-music** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-AUDIO-01 | S | major |  |  | landed | c0eb9918 — Sound sets and the range fix. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | On main five sound sets are off, so a build made plainly from main has no beam, knock-out, launch, struggle or transformation sound; Orb's build has three of them on… |

**camera** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-CAMERA-01 | S | major |  |  | landed | d83c38dd — Also 8ab87d98, b77a59c2, 89e7c1a7. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | The camera Orb played (swing, peak launch shot, launch director, close brawl, readable size, 70/30 share, follow-through, flight reveal) switches on only when the game… |

**combat-choreography** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-COMBAT-14 | S | minor | GW1 |  | landed | e77ad69a — Combat GW1a rows. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | The mixed string's switch reads 'on' in the played build but no game code reads its data file; the feature comes from parked files outside main. |

**controls-feel** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-CONTROLS-02 | M | major | GW1 |  | landed | 7d232b6f — Pad group and pins. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | The pad as the owner plays it is not the default in data: eleven input switches are off on main and on in both played builds only through the private page's switch table. |
| A-CONTROLS-06 | M | major |  |  | reported | ff078f12 (parked, gated) — parked and gated, waiting for its window (EP status 1, 2026-11-14) | No moveset coverage probe exists: the nearest tool presses each input alone for 90 ticks and its saved result is from a tree of 1 November. |

**encounter-systems** (6)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-AI-05 | S | major | GW1 |  | landed | c3507bfc — Director rows. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | Main's computer-opponent data is not the played build's: Easy's pace matching, the beam pacing against a human, and the computer's hold-and-release beam are on in the… |
| A-AI-10 | S | minor | GW1 |  | landed | 8006fe3d — Landed 8006fe3d (X-06): the computer now answers a held charge by repetition and Medium charge-only falls from 100% to 45%. Pushed (0d21624b and later). The difficulty bands stay not met on scripts, waiting for human play, for Easy charge and Medium kit. | The fix for Orb's remark that the computer perfect-blocks charged attacks too easily is parked and not on main: its data key is in the schema but in no data file and no… |
| A-AI-13 (nice) | S | minor |  |  | briefed | wave 1 brief (docs/ep/sprints/A1-sprint.md) | The parked one-versus-many work was last rebuilt on 2026-10-16 and applies by exact-text patches; whether it still applies to today's director code is not evidenced. |
| A-COMBAT-05 | S | major | GW1 |  | landed | 89eca66d — Stray beams; also f12dbace, 7b119859, 2dd33c0d. GW1b landed (7b69eafc..b624340a); mapping confirmed by the EP, 2026-11-22 (gw1b-row-mapping-draft.md). | A released stick beam that cannot start waits up to 90 ticks and then fires into whatever the player is doing; open since Orb's last play. |
| A-COMBAT-11 | S | minor | GW1 |  | landed | 89eca66d — The second stray-beam fix, in the same park. GW1b landed (7b69eafc..b624340a); mapping confirmed by the EP, 2026-11-22 (gw1b-row-mapping-draft.md). | RT + B stays a signature for as long as the fighter is not channelling, not for 12 ticks, because the rule reads state and not time. |
| A-MODES-07 | S | major | GW1 |  | landed | c3507bfc — Match-end check and ending rows. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | On main the rules that end a match as the last played build did (knockout only by a finishing move, wear for an idle player, the last event after the time cap) are… |

**ep** (16)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-ANIM-06 | S | minor |  |  | not started |  | The animation runtime, its tools and its data (render/anim, data/anim) are on no director's owns line; Animation owns only art/animation and docs/animation. |
| A-CODE-01 | L | blocker | GW1 | A-AI-05 A-AUDIO-01 A-CAMERA-01 A-CODE-03 A-CONTROLS-02 A-ENERGY-04 A-MODES-07 A-MODES-15 A-RENDER-01 A-WORLD-01 | landed | 9254c968 — Closes: golden equals the target, switch-diff 0 of 5 data rows. Proof in 490e610d; last pins b0e20f9a. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | Main does not hold the game Orb plays: 72 of the 92 build switch rows differ between main and Orb's solo build, so a fresh clone, CI and any desktop build made from main… |
| A-PROCESS-02 | S | major |  |  | reported | EP row; Production Ops draft in docs/production/backlog-draft.md — Partial draft: the register and the corrective plan are in; it waits on the EP's owed list, QA's bug list and the parked-folders list. The EP owns and commits it. | There is no single backlog: open work sits in the corrective plan, the EP's messages and per-machine memory notes, parked folders, a git-ignored homework folder and… |
| A-PROCESS-03 | M | major |  |  | briefed | EP's own, under way (docs/ep/sprints/A1-sprint.md) — Tools' group landed in 191e5e30; one owner's group at a time, screened before each push. | The working tree carries 14,805 uncommitted paths, including run records, parked work, the terrain plan and three QA tool edits, so the repository does not hold the… |
| A-PROCESS-06 | S | major |  |  | not started |  | The P0 to P5 roadmap in CLAUDE.md no longer describes the project: no phase gate result is on record, P3 and P4 name systems Orb put on the backburner, and the… |
| A-PROCESS-07 | S | major |  |  | not started |  | The corrective plan of 2026-11-07 has not been kept: 13 of 27 rows have no closing entry, 8 items have neither a commit nor a record, and two wave-1 items due before… |
| A-PROCESS-08 | S | minor |  |  | reported | EP row; Production Ops draft in docs/production/token-record.md | No weekly token record exists: the EP has no clean figures for the last three weeks, so milestone lengths in weeks can only be estimated. |
| A-PROCESS-09 | S | minor |  |  | not started |  | The /sprint-plan and /sprint loop is installed but has never run, and its input, the audit's path-to-Alpha page, does not exist yet. |
| A-PROCESS-10 | S | minor |  |  | not started |  | The project's running state depends on one EP session: four commands hard-code its session id, and its handover notes live in per-machine memory rather than the… |
| A-PROCESS-11 | S | minor |  |  | not started |  | CLAUDE.md and ADR 0005 still tell every session the project is on a Pro plan with no workflows, against Orb's standing order of 2026-11-06. |
| A-PROCESS-13 | S | minor |  |  | not started |  | The director roster has no Alpha mapping and carries stale parts: charters list backburnered duties, one charter's model differs from the generator, and a director owns… |
| A-PROCESS-14 | S | minor |  |  | not started |  | The commands the sprint loop replaces are still live: /crunch is tracked with its 2026-11-01 priorities, /overnight is live but never committed, and the README lists… |
| A-PROCESS-15 | S | minor |  |  | not started |  | The standup command does not read CI first, although the corrective plan's CD-20 asks for that step in both the playbook and the standup. |
| A-PROCESS-16 | S | minor |  |  | reported | EP row; Production Ops draft in docs/production/done-tests.md | 'Done' exists only as one general rule; no page lists each Alpha feature with its own done test, and the exit criteria are not referenced from CLAUDE.md or the playbook. |
| A-RENDER-07 | S | major |  |  | not started |  | No record ties a visible landing to its side-by-side: landings arrive as batches, the gate records of the last five builds name no side-by-side, and 214 of the 229 files… |
| A-RENDER-11 | S | minor |  |  | not started |  | The look gate's reference build is still d3f1ca0e of 2026-10-15, which predates the globe ground and everything Orb plays now, so a same-tick side-by-side against it… |

**game-design** (3)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-COMBAT-15 | S | minor |  |  | landed | 970d15a6 — The six workshop items placed (Game Design). The EP confirms the row closes. | Six of Orb's 'workshop this' combat items have no decision: beam stages, the timed swat, the catch, what RT held does, the taunt before a signature, and whose stick… |
| A-CONTROLS-04 | S | major | GW1 |  | landed | 701cf676 — Flight 3,500 and launch travel 1.5 in data/fight/power.json (Simulation's grant-data-gw1b.patch). GW1b landed (7b69eafc..b624340a); mapping confirmed by the EP, 2026-11-22 (gw1b-row-mapping-draft.md). | The flight speed the owner preferred (3500) exists only as a slider on the private browser page; the data's default is 5000, the energy model that reads it is off on… |
| A-ENERGY-02 | S | major |  |  | landed | 970d15a6 — The model page (Game Design). The EP confirms the row closes. | No single written page states the model: it is spread over six design pages, the oldest still a proposal that disagrees with the code on the brink, and none covers… |

**legal-ip** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-LEGAL-09 | S | major |  |  | landed | ae01d434 — Legal's ruling on the itch.io page under the working title, on conditions (in RL-261 to RL-266). | Whether a restricted, key-only itch.io page may go up before the title search is not confirmed anywhere: Legal's own page and the audit directive both say the search… |

**orb** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-LEGAL-10 | S | minor |  |  | landed | ae01d434 — Legal's permission page and contributor note (ae01d434) plus Orb's licence "GO" in vision.md; closed on the EP's word, 2026-11-13. | The owner's one-line licence choice is not on record, so the build says the licence is not chosen yet and no plain permission page exists. |
| A-WORLD-14 | S | minor |  |  | landed | 8d157e9a — Orb accepted decision 2 ("Go with recommendation on all", vision.md, 8d157e9a); closed on the EP's word. The default itself lands with A-WORLD-01 in GW1. | No default world is decided: Orb's solo copy opens on planet 7 through a shortcut's page word, LAN fixes planet 7, and main's menu matches play the hand-made arena,… |

**performance-platform** (3)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-PERF-04 | S | major |  | A-TOOLS-01 | not started | wave 2, from Saturday 14 Nov | Nothing about frame rate, loading or memory has been measured on the build Orb last played, and no windowed native frame record exists for any commit after d7647634… |
| A-PERF-06 | S | major |  | A-TOOLS-01 | reported | 231957c03 — Performance's quiet window on 77c7f294e puts the desktop game's start at 11 to 15 s to the menu (docs/perf/quiet-window-2026-12-07.md, 231957c03). Marked reported on the EP's ruling, 9 December. The faster boot step (e20a35e05, 12.4 s to 2.7 s headless) landed after that reading. | No loading time is on file for the desktop game with menus, the tile ground and generated planets; the last native figure predates all three and was already 15 s on a… |
| A-PERF-07 | S | major |  | A-TOOLS-01 | landed | 68d5b9f3 — Desktop memory and its growth over two hours are measured and saved on both platforms (Windows 15.5 MiB an hour against 130 before). From git, 28 Nov. | Memory has never been measured on a desktop build, and growth over time is marked not measured, so the soak's 10% growth line has no baseline. |

**production-ops** (3)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-PROCESS-01 | S | major |  |  | landed | 3fe3d13e — change-control.md and ideas-log.md landed in 3fe3d13e. Logging and pricing are in force; the post-freeze half waits on Orb's decision 23 (asked at A6). | No written change-control rule for the feature freeze and no ideas log exist, and the EP's playbook points to neither. |
| A-PROCESS-04 | S | major |  |  | landed | 3fe3d13e — risk-register.md rewritten, landed in 3fe3d13e. | The risk register is the starting set of 2026-09-28, never updated, and lists none of the risks that have since happened. |
| A-PROCESS-05 | S | major |  |  | landed | 3fe3d13e — milestones.md, milestone-rows.md, status.json and tools/ landed in 3fe3d13e. | There is no milestone tracker or live roadmap, and the Production Operations director who owns them has no commit in the project's history. |

**qa-balance** (9)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-AI-03 | S | major |  | A-AI-04 | reported | 471d1d4d — Medium and Hard win rates on Orb's scheme (docs/qa/readings/x06-*.md); the bands for Easy charge and Medium kit stay not met on scripts, waiting for human play. (EP and the stand-in's exit-status page, 2026-11-23) | Medium and Hard have no win-rate record for Orb's scheme on any build since 2026-11-01; the only figures on a design page are 0 wins at each level from 10 matches. |
| A-AI-04 | S | major |  |  | reported | 471d1d4d — Win rates on the played build's own data (a-code-02-shipped-batch.md and the X-06 readings). (EP and the stand-in's exit-status page, 2026-11-23) | No win rate has been measured on the played build's own packed data: every record was made on a scratch tree with patches laid on, by a Tools script that is not in QA's… |
| A-AI-11 | S | minor |  |  | reported | 471d1d4d — Cell size for telling neighbouring bands apart (X-06 final read, 15 cells). (EP and the stand-in's exit-status page, 2026-11-23) | Forty matches a cell cannot tell neighbouring bands apart (about 15 points either way), and the drop the EP flagged, 65% to 45% for Easy, is inside that noise and was… |
| A-COMBAT-08 | M | major |  |  | reported | 471d1d4d — Measuring tools: X-13 match checklist, X-16 sidestep, X-17 beam sources have first readings (docs/qa/readings/); not all readings meet their lines. (EP and the stand-in's exit-status page, 2026-11-23) | No tool measures X-03 (move coverage), X-04 (forms reached), X-13 (the pillars in one match) or X-16 (beam escape), and X-17's beam trace has no count. |
| A-QA-03 | S | major |  |  | landed | 471d1d4d — The bug list holds Orb's 52 reported problems (docs/qa/readings/a-qa-03-bug-list.md); meets its own words. (EP and the stand-in's exit-status page, 2026-11-23) | The bug list holds 1 of the 52 problems Orb reported in play from 2026-11-01 to 2026-11-09, and its newest entry is dated 2026-10-03. |
| A-QA-04 | M | major |  |  | reported | 471d1d4d — Balance between the two fighters read on the played build (docs/qa/readings/a-qa-04-balance.md). (EP and the stand-in's exit-status page, 2026-11-23) | Balance between the two fighters is not measured on the build Orb plays: the last full reading (48.9%, in band) is from 3198301f on 2026-10-14 with main's data, which… |
| A-QA-07 | S | minor |  |  | landed | 471d1d4d — Status and severity fields on the bug list (same reading); meets its own words. (EP and the stand-in's exit-status page, 2026-11-23) | The bug list has no severity field (it has a release horizon and a closing step), and its title still names the prototype. |
| A-QA-09 | S | minor |  |  | landed | 471d1d4d — The scripted player on Orb's scheme (qa/godot/orbs_player.gd); meets its own words. (EP and the stand-in's exit-status page, 2026-11-23) | The scripted player that matches Orb's scheme lives in Tools' gauntlet, plays 40 matches in slot 0 only, and fired no beam in the recorded cells. |
| A-SAVES-01 | S | major |  |  | reported | 471d1d4d — Replay-verify reading (docs/qa/readings/a-saves-01-replay-verify.md). (EP and the stand-in's exit-status page, 2026-11-23) | No record on file shows a replay saved by the baseline build verifying to its last tick on that build, and the first real LAN save has not been put through the report… |

**rendering-techart** (3)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-PERF-08 | S | major |  |  | briefed | wave 1 brief (docs/ep/sprints/A1-sprint.md) | The game sets no window: there is no display section in the project file and no fullscreen, resolution, vertical-sync or frame-cap setting in code or in the options. |
| A-RENDER-01 | M | major |  |  | landed | ae41bc06 — Globe ground default; VFX fc0c0a12 (meteor default). GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | The look Orb plays (globe ground, crater look, meteor trail, the swing camera that rides with it) is switched on only by launch words; on main the default is the older… |
| A-RENDER-04 | M | major |  |  | landed | ae41bc06 — Crater look default. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | The black, flat-brown crater has a still and a proven cause (a beam's scorch filled per vertex on coarse tiles), but the fix is on only by a launch word, is parked for… |

**simulation-engine** (4)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-CODE-02 | M | major |  | A-CODE-01 | landed | 490e610d — Target golden, gates shipped, the GW1a frame. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | The golden record and five gates are valid only with the switches off, so the configuration Orb plays has no golden record and was verified by a pack read and a smoke… |
| A-ENERGY-04 | S | major | GW1 |  | landed | 490e610d — Energy on; pins e4666d82, f733d704, 88b51569. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | The "one energy model" is off in the data on main and in both played builds, and is on in Orb's build only through a code patch the page tool writes, so main does not… |
| A-ENERGY-05 | M | major | GW1 |  | landed | ab813cef — Meters zero; also cf17c9f6 and the gw1b-energy set 701cf676, a28b3c0c, b099e7fb. GW1b landed (7b69eafc..b624340a); mapping confirmed by the EP, 2026-11-22 (gw1b-row-mapping-draft.md). | The backburnered hero and villain meters, hiding and ambush, and signature variants by biome still act in every match: they change damage, energy regain, beam contests… |
| A-NET-05 | S | major |  |  | landed | f068b697 — Landed with B1 (f068b697..f70afd08); the EP's "parked" was stale (EP, 2026-11-20). The stand-in notes no saved record of the refusal (a replay from another build is refused with a plain message) yet; kept landed pending the EP's word. | A replay carries a hash of its data, its format and its input version but no build id, so a replay from a build with the same data and different code is run and fails at… |

**tools-pipeline** (13)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-CODE-03 | M | major |  |  | landed | 9254c968 — Planet entry and probe. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | Orb's solo build carries code that is not on main: the preview patches a scratch copy of the main scene to add the planet entry and a state probe, and main's own menu… |
| A-CODE-04 | L | major |  | A-TOOLS-08 | landed | f391fec4 — Landed f391fec4, but 55 check scripts are unreviewed (stand-in's exit-status page, 2026-11-23); kept landed pending the EP's word. | CI runs 116 of the 262 check and test scripts: none of the input, audio or UI checks, one of 26 camera tests, 5 of 65 director checks, no animation or effects check, no… |
| A-ENERGY-06 | S | major |  |  | landed | f391fec4 — A-TOOLS-09: the backup plan is landed; where the second copy lives is still Orb's answer. | The tool X-15 names does not measure X-15: the two-fighter ratchet counts four spellings of "exactly two fighters" and says nothing about fighter-specific code. |
| A-LEGAL-02 | M | blocker |  |  | briefed | wave 1 brief (docs/ep/sprints/A1-sprint.md) | No desktop package for an outside tester can be made today: the build workflow needs a recorded approval file that does not exist, the package text step reads a notice… |
| A-MODES-08 | M | major |  | A-MODES-01 A-TOOLS-01 | landed | e5618ab3 — Mode smoke suite; earlier park e702e058. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | No mode smoke suite exists: the one smoke check drives the browser build by clicking fixed screen points and failed once when the menu layout changed, and the desktop… |
| A-TOOLS-01 | L | blocker |  | A-CODE-01 A-CODE-03 A-LEGAL-02 | reported | CI run 43589936940 (owner-private, green, 53 steps, Linux hash matches); local one-command build db4f85a2, proof d3d5bd66 (local) — CI part met (EP status 3, Sat 14 Nov 03:50). Not closed: the first desktop build is still to be compared by stills on the same replay, Windows then Linux (A1 build step 6). | No one command or CI run makes the Windows and Linux desktop builds of the game as Orb plays it, the solo game included: the only desktop workflow has never run, would… |
| A-TOOLS-07 | S | major |  |  | briefed | wave 1 brief (docs/ep/sprints/A1-sprint.md) | A build carries a commit and a date but no version number, the Windows program's version fields are empty, no changelog file exists, and whether the game shows its build… |
| A-TOOLS-08 | S | major |  |  | landed | 047d4037 — Also f391fec4 (EP status 1). | The Godot check job's time swings from about 35 to 62 minutes on unchanged game code against a 75-minute limit, and the network job has reached 86% of its 60 minutes, so… |
| A-TOOLS-09 | S | major |  |  | landed | f391fec4 — Landed f391fec4 (plan, docs/tools/backup.md). Second copy: Orb named a new folder on their E: drive on 14 November, 00:30 (docs/ep/vision.md, "Backups and the night"), and the EP ran backup-kept.mjs into E:Claude ModzMeridian backups that night: 20,409 files (1,436 MB) copied and verified whole. So the earlier "place still open, no copy made" is out of date. Not on record: any copy since, or whether that folder still holds the builds Orb has played since 14 November (the folder was 2.9 GB on 13 November). The EP asks Tools to say. Refreshed 2026-12-09: the EP copied 4,055 new files (343.9 MB) to the E: folder and a verify read all 24,464 files with 0 problems (the copy is whole). | The owner's builds, play files, reports and clips sit in one git-ignored folder of about 2.9 GB on one disk, with no backup plan written anywhere. |
| A-TOOLS-10 | S | minor |  |  | landed | 047d4037 — Also f391fec4 (EP status 1). | The playbook's build-verification rule cites a script that is not in the repository and a tool name that matches no file; the tracked check that exists reads browser… |
| A-TOOLS-13 | S | minor |  |  | landed | dce749fc — The Windows job (windows-local) landed in dce749fc, fixes 5bf9ff46 and 575bf093; third dispatch green (run 44898139674): the Windows build's bench hash equals Linux's (cc3a8b1d073bf222). Record: docs/tools/runs/d168a518/windows-local-dispatch-1.md. Earlier: 047d4037, f391fec4 (EP, 2026-11-21). | No CI job ever starts a Windows build: every job runs on Linux, and the desktop workflow reads the Windows program's bytes without running it. |
| A-TOOLS-15 | S | minor |  |  | landed | f391fec4 — A-TOOLS-09: the backup plan is landed; where the second copy lives is still Orb's answer. | Corrective item CD-21 (stop silent passes: 'grandfathered', 'report only' and 'CHECK' lines that print as exceptions in the site builder and the clip kit) has no commit… |
| A-UI-02 | M | blocker |  |  | landed | 9254c968 — Report hook; the re-cut 5963d224 is a park commit. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | On main, and so in any plain desktop build, the one-press report and 'Save this match' save nothing: the hook that writes the match file is added only by the LAN kit and… |

**ui-ux** (8)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-MODES-01 | M | blocker |  |  | landed | e5618ab3 — UI A1 menus (start flow). GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | The start menu has no list of modes: its rows are one or two players, each player's device, the computer's level, five comfort boxes and Start, so six of the eight Alpha… |
| A-MODES-06 | M | blocker |  | A-MODES-01 | landed | e5618ab3 — UI A1 menus (fighter pick). GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | There is no fighter select: a match's fighters default to the first two ids of the roster file, so player one is always the Protagonist and player two always the rival. |
| A-MODES-11 | S | major |  |  | landed | e5618ab3 — UI A1 menus (Quit row). GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | With a pad alone a player can go back to the menu but cannot close the game: the pause and match-over lists have no quit row, and the only quit is the keyboard's Escape,… |
| A-MODES-15 | S | minor |  |  | landed | e5618ab3 — Rail by default. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | The Rail menu the owner picked is switched off on main and on only in the played build, so a candidate built from main shows the older menu card. |
| A-UI-01 | S | blocker |  |  | landed | e5618ab3 — Pause clock. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | With the Rail menus on (as in the build Orb played), the pause menu's slide-in is timed on a HUD clock that the game stops while paused, so by reading the code the rail… |
| A-UI-04 | M | major |  | A-UI-01 A-UI-06 | landed | e5618ab3 — Rail by default. GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | Making the Rail the default is unfinished: its switch is off on main, three older HUD checks fail with it on, Tools' smoke test clicked the wrong place on it, its checks… |
| A-UI-06 | S | major |  |  | landed | e5618ab3 — Menu fixes (d-pad). GW1a landed (b20020b4..b0e20f9a); mapping confirmed by the EP, 2026-11-20 (gw1a-row-mapping-draft.md). | The start menu's d-pad behaves unevenly, as Orb reported: Up from the top row jumps to Start while Down from the bottom row stops, and Left or Right on the Players row… |
| A-UI-09 | S | major |  |  | landed | ed1591cb — UI's screen sweep, docs/ui/runs/09e2de07/screen-sweep/: all 24 menu states measured on the landed menus, smallest text 14 px, nothing cut off at 1280x800, 5 menu stills kept; stills with fighters held back by the rule. 09e2de07 is the run folder; the landing commit id follows in the EP's next push (EP, 2026-11-21). The landing commit is ed1591cb (exit-status page, 2026-11-23). | X-22 cannot be measured today: there is no still of any screen at 1280 by 800 and no tool that sweeps every screen at that size, only plan-level checks of the older… |

**world-environment** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-WORLD-01 | M | blocker | GW1 |  | landed | 3aaac98c — The flip: the round planet is the world every match starts on. Also df0e5942, 2917d4e4, aef24cf1, 139a4613, 37ac9a46, 991af282, d43cc312. GW1b landed (7b69eafc..b624340a); mapping confirmed by the EP, 2026-11-22 (gw1b-row-mapping-draft.md). | On main the round planet is not the game's world: a match with no planet setup key plays the old hand-made arena, the menu never sets that key, and Orb's globe build… |

**Added since the path, outside the register** (5 items; they have no register row, so they are listed apart and not counted in the 77 rows above). They belong to window GW1c; each shows its own state.

| Item | Owner | What | Status | Evidence | Where it came from |
| --- | --- | --- | --- | --- | --- |
| ADD-A1-01 | world-environment | Selectable planet sizes (Orb counts A1 with small, medium and big): each generates, plays and holds the shipped quality on Orb's PC, and its frame cost is read in a quiet window. | reported | ac4ba152 (medium, GW1c); 85b2b9b2 and 3db4a4f8 (small, medium and big offered, 26 Nov); a clear opening on every size (touchClear on) landed in window 8 (4613fe5b1); window 9b opens fights 2400 to 3100 from the nearest town (0f112eaa5); window 10 (f91f9c826, golden ad8cf006, on main 6a79e695e) starts the lower fighter hovering level with the other, so every opening is in the middle band (Game Design's ruling C, docs/design/rulings-2026-12-08.md), with the air arrival (animation 6ade096e1, no dust or rubble 36d89e4d0, camera 9dd364b76) and World's shallow band (2a6da6ce8) | Orb, 2026-11-13 night (ideas-log ID-22) |
| ADD-A1-02 | world-environment | Terrain (World, with Camera): terrain step 2 (globe-step2) re-cut so Camera's chase check passes, then the path's terrain rows. | not started | planned in docs/ep/sprints/A1-sprint.md | Orb, 2026-11-13 night (ideas-log ID-22) |
| ADD-A1-03 | world-environment | Destruction (World, with VFX): craters and trenches drawn where you stand, and buildings breaking at every tier without the rebound Orb saw. | reported | 5263c1a6 (plan); GW1b riders 088264b3 (wall cone) and 78081692 (bounce count) | Orb, 2026-11-13 night (ideas-log ID-22) |
| ADD-A1-04 | rendering-techart | Clipping (Rendering, with Animation): fighters' feet meet the drawn ground, and no fighter sinks into a crater or a building. | reported | ff02e386 (clipping); e7d544ea (foot slice, GW1a); the clipping re-cut, feet 1.0%; window 9b: a body's own column keeps its lift (ea1108579), and feet_check --size=big --split passes on that tree (0 of 1628 samples over; docs/rendering/runs/406ce591/w9b-feet-fix). The check now fills tiles on the steady clock (fdc18fbce), so whether a player can still see the earlier sunk stretch on a big planet is Rendering's to say; 8 December, Rendering: the sunk stretch is not gone. A slow machine shows the foot 26 to 29 units off the drawn ground (41 of 105 samples over 8); a machine that keeps up shows 8 to 11 units, in a wet dent the coarse tiles cannot follow (docs/rendering/runs/fdc0ed4d/tile-fill-boot/readings.txt, section 1). Window 10 (6a79e695e) did not carry Rendering's fair rebake; it landed in window 11 (4f1e119bb, main 8c330dffc): ground rebakes part by part in fair order, so a mark near the fight shows in a frame or two (replaces the held feet-first patch). Whether the sunk stretch is gone on a slow machine is Rendering's to read and not yet reported, so the row stays reported. The EP gate now runs feet_check on the slow fill at all three sizes, each with its own time limit (54056c176); no result is recorded yet. Still open: the wet dent (waits on World's dry-or-flood question) and the wet dent (waits on World's dry-or-flood question) | Orb, 2026-11-13 night (ideas-log ID-22) |
| ADD-A1-05 | encounter-systems | Launch rebound bug (Encounter Systems, with World): a fighter that bounces off something in the background must not ricochet on an unrealistic path. Done test: no launch rebound leaves a structure or terrain at an angle or speed the contact cannot explain, read over seeded launches, plus Orb's eye at A1. | reported | 088264b3 (wall cone), 78081692 (bounce count); window 8 landed the bounce cap by power tier (4966002fb), launches scaled by tier (d0dde31a9) and no chase catch on a B send until the body is down (cfb501229) | Orb, 2026-11-14 (ideas-log ID-24) |

## A2. Safe to hand out; two real Steam Decks have run it — 41 rows

**accessibility-localization** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-ACCESS-01 | S | major |  |  | reported | a1027f0d (re-marked at 30f9c097: 40 pass, 1 fail, 2 missing, 4 unproven; C8 and V5 pass) | There is no accessibility pass or record newer than 2026-10-31 and no runs folder for the area, so the accessibility items of the 'before an outside tester plays' list… |

**audio-music** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-AUDIO-03 | S | major |  |  | reported | 55139409 (Orb's ten-minute listening sheet; the listen is owed) | Nothing in the area is proved by ear: Audio's pages say nobody has listened, and Orb's latest word (2026-11-09) is that the crackles sounded bad, with no record of… |
| A-AUDIO-04 | S | major |  | A-PERF-01 | reported | e5826cd8 — Changed 21 Dec: desktop Windows, Linux and macOS, no browser version (ADR 0016). The Deck part waits on Orb (question 2). Earlier: EP, 2 December: the headless half is on both runners (the 27-line sound proof); the Deck's four by-hand sound rows are not run. | Sound on the Alpha's platforms (a Windows desktop build, Linux, the Steam Deck) is not evidenced: every proof is the browser build in Chrome, the only audio project… |

**camera** (3)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-CAMERA-02 † | S | major |  |  | landed | 0e3b7db3 — Carries the parked safeguards (cd04). EP confirmed, 28 November. | Two flash safeguards for the camera are parked and not on main: the scroll limit under reduced motion or reduced flashing equals the ordinary one (0.045), and no camera… |
| A-CAMERA-03 | S | major |  | A-UI-09 | landed | b38470f88 — Camera's 1280 by 800 framing landed in window 8 (b38470f88); readings before and after (989c0d17). The EP reports the window landed, 7 December. | No camera test or saved record runs at the Steam Deck's 1280 by 800: every camera test fixes 1280 by 720, and UI's own paper says a plate crosses the 30% pane by 70 px… |
| A-LEGAL-01 † | XL | blocker |  | A-CAMERA-01 A-LEGAL-08 A-RENDER-01 A-RENDER-04 | reported | f61eb8c2 (VFX: the clash capture) — Reported, part of the reading (EP status 4, Sat 14 Nov 04:50). | On the globe (tile) ground that every build Orb plays uses, the last pixel flash reading failed in both normal and reduced modes (clash 5.5 and 6.5 a second against a… |

**controls-feel** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-CONTROLS-03 | S | major |  |  | landed | d0e48be5 — UI unplug pause landed with Orb's yes (EP status Mon 23 Nov 14:53). | A pad unplugged mid-match does not pause or show a notice: player two's fighter is handed to the computer and player one is moved to the keyboard while the match runs on. |
| A-CONTROLS-07 | S | major |  | A-PERF-01 | not started | Waiting on Orb (question 2: does the Steam Deck wait until after alpha). | The Steam Deck's built-in controls have never been tried: no run on a Deck or through Steam's pad layer is on record, and the project's own Deck page marks it untested. |

**ep** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-ACCESS-04 | S | minor |  |  | reported | 6d2874cd — CD-14 progress cell filled by Accessibility (6d2874cd): three of four parts done, the fourth waits on G8. The EP corrects the row to reported, 6 December. | Corrective item CD-14 has an empty progress cell and no commit or record names it since 2026-11-07, although one of its four parts (a brace button on pads) is in fact… |

**legal-ip** (4)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-LEGAL-03 | S | major |  | A-LEGAL-01 A-LEGAL-08 | landed | 4af99c1e — Started early, in A1, as the path says. Landed on the EP's ruling, 2026-11-30. | The list of gates that must be green before an outside tester plays did not exist before this audit, and several of its gates have no saved record or no tool. |
| A-LEGAL-05 | S | major |  |  | reported | 3e4d977a, c8dd139e (tester note and sheet; QA's guide) | The tester note is a draft for the owner to send, its review row is still open on two conditions, and nothing records how a tester confirms being an adult or agrees to… |
| A-LEGAL-12 | S | minor |  |  | landed | 2a038fb8 — Legal's RL-376: one set of privacy words (PW-1 to PW-6) carried word for word by the testers' README and the tester note (2a038fb8). The EP rules it landed, 6 December; the sitting page's part 4 uses the same words (f7d3012f). | The privacy words differ between the package README, the in-game About page and the tester note, and none of the words inside a build mention the two-PC link or the… |
| A-TOOLS-06 | S | major |  |  | landed | ad216a12 — Legal kept, changed or retired table committed (docs/legal/desktop-build-rulings.md section 5, RL-291); closed in substance by RL-261 to 263 and RL-277. EP, 28 November. | The desktop package rules were written for private test builds and conflict with an Alpha on itch.io: files are kept one day, the run is deleted after hand-over, no link… |

**orb** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-LEGAL-07 | S | major |  |  | not started |  | The report channel is undecided: the owner's words were to convert an existing server, Legal's first flag says not to, and no record settles the three items Legal wants… |

**performance-platform** (3)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-CONTROLS-08 | S | minor |  |  | reported | 231957c03 — Performance read it in the quiet window on 77c7f294e (docs/perf/quiet-window-2026-12-07.md): press to the game's first answer is under 50 ms, drawing not included. The drawn half is in Orb's one-click kit, which is waiting. | The press-to-picture latency record is not current: it measures the browser build with keyboard presses on 22 and 23 October, before the right-stick scheme, and nothing… |
| A-PERF-01 | M | blocker |  | A-LEGAL-03 A-TOOLS-01 | not started | Waiting on Orb (question 2: does the Steam Deck wait until after alpha). The Linux part stands. | No Linux build has ever drawn a picture or run on a Steam Deck, so whether it starts, whether every shader runs on the Deck's driver, and how it performs are all… |
| A-PERF-03 | M | blocker |  | A-TOOLS-01 | reported | 02142700, 7d098f87 (Deck bench kit; Linux self-test run 46509842344) — Waiting on Orb (question 2: does the Steam Deck wait until after alpha). | There is no one-click bench a Deck tester can run that saves a file: the existing kits are Windows batch and PowerShell, and the game's own bench prints to the console… |

**qa-balance** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-QA-02 | M | blocker |  | A-TOOLS-01 A-TOOLS-04 | landed | 2701e69c — Soak harness for the shipped package; Linux workflow cae303f2; two-hour soaks pass on Windows and Linux (7570ccd6) and the memory growth is gone (68d5b9f3). From git, 28 Nov. | No soak test exists for the Godot game: nothing records crashes, hangs, script errors over hours or memory growth on Windows or Linux. |
| A-QA-11 | S | minor |  |  | landed | 6c843db1 — QA re-checked GB-002, GB-003, GB-005, GB-006 and GB-007 on 7ead0e3d: all hold fixed (docs/qa/runs/7ead0e3d/gb-recheck). On main; the EP rules it landed, 6 December. | Five older bug entries (GB-002, GB-003, GB-005, GB-006, GB-007) are open or fixed but never re-checked in play since 2026-10-02. |

**rendering-techart** (5)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-PERF-05 | M | major |  |  | briefed | 0ef738d7b (part: the collapse spike) — Part of the row: the collapse spike fix landed in window 8 (0ef738d7b); Tools had traced the step to a match change (df3e87a3, c73c0cc1). The beam-width cost and the Medium aura cost (L13) are still open, so the row stays briefed. Performance's collapse reading on 77c7f294e is void and still open (231957c03). | The frame spikes Orb has felt since 2026-11-01 are still open: two causes were fixed on main but never re-measured, and the building sweep after a blow and the launch… |
| A-RENDER-02 | M | major |  |  | landed | 0b5dd7a6 — Both faults have a still, a cause, an owner and a bug row. Feet fixed (2a0cbd78, 6440e907). Window 5 turned the flatten switch on (ee68d8b3, 295273da; golden 3c6ba52a); PR-049 is QA's and stays open until QA re-reads it. This row is the cause and owner of each fault, and stays landed. | Two look bugs from Orb's play of 6a30b4c9, fighters clipping into the ground and a row of three humps in a crater, have no still, no owner, no cause and no row in the… |
| A-RENDER-03 | S | major |  |  | reported | 0b5dd7a6, 2638d156 (both halves explained; the hump fixed by 89106312) — The black line is the split divider, as designed. The ocean hump is GB-011's lake wall, fixed on main (89106312). The row closes with GB-011 when Orb confirms in play. | A thick black diagonal line across the whole picture, found when Tools replayed Orb's 'hump of ocean water' report, has stills but no cause and no owner, and the hump… |
| A-RENDER-08 | S | major |  |  | landed | 115bcc1f — Acceptance (EP, 2 December, either/or): the first use's frame, alone or together with the frame before it, costs no more than one median plus 4 ms, or two medians plus 4 ms; either holding is a pass. Both warm-up parks are on main since s473 (ae340199, 115bcc1f). The clash and meteor passes were measured on the parks (63b70ab0), not re-measured on main. | The boot warm-up's list does not name the clash, meteor trail or blast-head shaders, the park that warms every first draw in the real pane has waited since 2026-10-22,… |
| A-UI-03 † | S | major |  |  | landed | 23d32119 | Developer keys are live in every build with no switch: F8 brings back the flash shapes from before Legal's conditions, F2 swaps in the old grey-box HUD with a health bar… |

**tools-pipeline** (11)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-LEGAL-06 | M | major |  |  | reported | a4f98516 — closed for testers' reports (a4f98516, dc6079b3); open: the LAN report script (lan-report.mjs), which blocks no tester gate; G13 red | Legal asked that report files be checked for account names and file paths before a tester sends them, and no such check exists; the LAN folder's report script points at… |
| A-LEGAL-08 † | M | major |  |  | landed | 191e5e30 — Part 1 landed in 191e5e30, its nightly in 59c6b195 and 781a82ac (Tools). The scheduled readings it waited for are recorded (docs/tools/runs/09aa0f44, 15 to 20 November). Landed on the EP's ruling, 2026-11-30. | The repairs to the flash measuring chain ordered on 2026-11-07 (CD-09) have no commit: the analyser file is unchanged, no flash reading runs on a schedule, the last… |
| A-MARKET-01 | S | major |  |  | landed | 86d59e1a — Owner, mode and scene added in 8e708c52. Landed on the EP's ruling, 2026-11-30. | There is no fixed shot list: the recipe file covers three of the six named shots and has no recipe for a transformation, a lap of the globe or a LAN 2v2 moment. |
| A-MARKET-02 | S | major |  | A-MARKET-01 | reported | 86d59e1a, 0e253033 (first archive entry, three shots ready) | No job renders the shots at a milestone and no archive exists: clips land in a git-ignored folder with no milestone name, no line on what changed and no backup. |
| A-MARKET-03 | M | major |  | A-TOOLS-01 | reported | a358d76d, f2eff4fb (a record of the Linux program's match; no clip is kept, none for Windows) | The capture hook exists only in a browser build, so the Alpha candidate's own Windows and Linux programs cannot be filmed, and a LAN 2v2 shot depends on a replay route… |
| A-MARKET-04 † | S | major |  |  | not started |  | Only GIFs get the flash check; WebM video and PNG sequences leave the kit with no verdict, and no page says how a public video is screened. |
| A-MARKET-07 | S | minor |  |  | reported | 9df3d1eb, 6262c80b | No rule says what happens to a shot when an old replay stops playing: a replay is refused on different data, and the page word that plays a saved match is a scratch… |
| A-TOOLS-02 | M | blocker |  | A-LEGAL-09 A-TOOLS-01 | reported | b154aea2 (upload script and store page checklist) — Open: how the download and reports reach the two friends is unanswered. | Nothing for itch.io exists: no page set-up note, key procedure, channel names, upload script or rehearsal record. |
| A-TOOLS-03 | S | blocker |  | A-TOOLS-02 | reported | b154aea2 (roll-back files) | No rollback procedure or release checklist exists, so nothing says how testers are returned to the previous build or which earlier build is the one to return to. |
| A-TOOLS-04 | M | blocker |  |  | landed | dc6079b3 — X-28 report logs and crash marker pushed (EP status Mon 23 Nov 16:53); crash check 7/7 on Windows and Linux. The EP did not say whether the hang half of the row is covered. | Nothing captures a crash or a hang: no game code writes a file when the game dies, the project sets no logging option, and match files are saved only on pause, match end… |
| A-TOOLS-05 | M | blocker |  | A-UI-02 | reported | c0a81982, 53a0a6ce, 9454fe81, 525882c4 (make-report and the game's own report zip on main) — Kept reported (EP, 2 December): no outside tester or Deck shown yet. | The one-press report folder works only on Orb's PC: its launcher is a Windows command file that runs Node against this PC's copy of the repository, has no size cap, and… |

**ui-ux** (6)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-ACCESS-02 | S | minor |  |  | reported | 23aa0098 (the Hit pause row is hidden; nothing reads it, so it is a missing row, M7) | The Hit pause slider is still shown on the Accessibility page and still has no reader outside the user interface, so moving it changes nothing (corrective item CD-14,… |
| A-LEGAL-13 (nice) | S | minor |  |  | reported | 9742bb85 (UI: AI line on the first screen) | In a desktop build the AI disclosure is not on the first screen: the start notice carries only the flashing words, and the AI line sits in README.txt and on the About… |
| A-SAVES-02 † | S | minor |  |  | landed | 0f08eb9a — Closed by the EP, 3 December: project runs keep their data in a separate dev folder (0f08eb9a), and the package is built locked (the desktop build workflow, the packaging tool and the LAN kit refuse an unlocked build). UI's probe on 9c272908: a saved Reduce flashing Off cannot reach a packaged program. | On main the lock that keeps Reduce flashing on is switched off, so a saved Off is read back at start-up, and every build shares one settings folder, so an Off saved in… |
| A-TEXT-01 | S | major |  |  | not started |  | No record shows that Orb has seen the menu, how-to, hint, notice or settings text: the strings list made for Orb's marks holds 1115 strings and its Mark column is empty… |
| A-UI-07 | S | major |  |  | landed | 9742bb85 | The feedback panel cannot be worked with a pad: a pad's only actions there are B or Start to close, so tags, Copy and Save need a mouse or a touch and the note needs a… |
| A-UI-10 | S | major |  |  | reported | 9742bb85, e3f6abbe (UI: settings survive a restart; restart_check) | Settings and remapped controls surviving a restart has never been tested across a real restart on Windows or Linux: the only tests rebuild the screen inside one process,… |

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

## NP. The next pre-alpha playable (Orb's list of 20 December) — 0 rows

_No register row closes here._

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

## A3. The fight's new rules, and LAN inside the game — 27 rows

**camera** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-CAMERA-05 | M | major |  |  | not started |  | The rig has no input naming this PC's player: the large pane goes to the one fighter of slots 0 and 1 with no computer driver, so the picture each PC shows in a LAN 1v1… |

**controls-feel** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-COMBAT-07 | S | major |  |  | not started |  | In Orb's last full match the player's fighter never left tier 1 while the computer reached tier 3; the transform chord has no hint. |

**encounter-systems** (4)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-AI-07 | S | major |  |  | reported | 564eae94, 9704eb9c (window 4) — Changed 21 Dec: the computer's beams come from the right stick only. Earlier: Kept reported (EP, 2 December): the run on a candidate is owed, and about two thirds of the computer's beams are still RT + B (the interim input). | No standing check proves the computer uses only inputs a player has: on main its signature is still the old B request that locks its rival, the hold-and-release check is… |
| A-COMBAT-01 | L | blocker | GW2 |  | not started | Changed 21 Dec (alpha-bar.md): no side-step tactic (ADR 0014), beams meet head-on; the step-off test is dropped. | Beam option A is not built: a beam is still an exchange that always reaches its target and is decided by a timed press, not by position. |
| A-COMBAT-02 | L | blocker | GW2 |  | not started | Changed 21 Dec: the RT signature inputs are dropped, the signature is the right-stick beam held to its top (7b04bd709, 5d048bdfa). The martial signature part is unchanged. | Signatures are not on Orb's inputs: RT + RB + a right-stick flick and RT + a flick cannot be pressed (the right stick is switched off in the input layer while RT is… |
| A-CONTROLS-05 | M | major | GW2 |  | not started |  | The latest count of unanswered presses is from an older build: 225 of 760 presses not honoured (30 percent), 97 of them with no word or buzz, and no count exists for the… |

**game-design** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-ENERGY-01 | L | blocker | GW2 | A-ENERGY-02 | not started |  | No stamina and no "body" number exist in any code or data, so the energy, stamina and health loop Orb defined for Alpha is a plan only. |

**legal-ip** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-LEGAL-04 | M | major |  | A-MODES-04 | not started |  | No ruling or package covers an outside tester playing the LAN modes: the locked package refuses any network code, and the LAN folder's terms name only the owner and the… |

**netcode-online** (8)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-MODES-04 | L | blocker |  | A-MODES-01 | not started |  | LAN play is not part of the game a tester would get: it reaches the game only through text patches the LAN kit makes to a scratch copy, and is started by Windows… |
| A-MODES-05 | M | blocker |  | A-MODES-04 | landed | 2dc00b8c — Play again and leave. The EP ruled it landed, 2 December. | A LAN match cannot be rematched or left to a menu: the program plays one match and tells both players to close both windows. |
| A-MODES-10 | M | major |  | A-MODES-04 A-MODES-06 | not started |  | Every LAN match is the same match: the seed, the planet and the fighters are constants in the LAN code, so nothing a player picks reaches a LAN game. |
| A-NET-01 | S | major |  | A-MODES-04 | not started |  | No LAN match on the played build (6a30b4c9) has a record from two real PCs: its only LAN records are nine rows with the second PC simulated inside one program, and the… |
| A-NET-02 | L | major |  | A-MODES-04 | landed | d7b37871 — The LAN steps on main (also 1d3da9db, 0525d5f4). The EP ruled it landed, 2 December. A tester's first setup without help is checked under the A2 tester rows, not here. | An outside tester could not set up LAN without help: the folder is built on the hosting PC with that PC's address written into the shortcuts, needs an administrator… |
| A-NET-03 | S | major |  |  | not started |  | A PC that falls silent is declared gone after 8 seconds, not the 5 seconds X-08 proposes, and no pulled-cable test on two real PCs is on record. |
| A-NET-04 | S | major |  |  | landed | 5ca0debd — Every LAN status as a state for UI. The EP ruled it landed, 2 December. | Every LAN status except a dropped PC (waiting, could not connect, could not start, out of step, match over) is shown only in the window's title bar, and a detected state… |
| A-PERF-02 | M | blocker |  | A-MODES-04 A-TOOLS-01 | not started |  | LAN play has no Linux build path: the LAN kit exports the Windows preset only, the Linux preset excludes the network code, and the launchers are Windows scripts. |

**simulation-engine** (3)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-COMBAT-03 | XL | blocker | GW2 |  | not started | Open: not asked since Orb asked for straight fights. Orb's state has a well switch, not checked against this row (unproven). | No gravity well exists in code: no well, zones, draw, snap or intent read, only two pieces of the LT speed ruling behind switches. |
| A-ENERGY-03 | M | major | GW2 | A-ENERGY-01 | not started |  | Energy's own numbers (start, cap, regain, charge rate, hit gain, guard drain and the older costs) are literals in code, shared by every fighter, not data. |
| A-ENERGY-10 | S | minor | GW2 |  | not started |  | A new kind of meter cannot be added as data: the loader accepts only the two backburnered meter names. |

**ui-ux** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-ENERGY-07 | S | major |  |  | not started |  | No record shows that a player can read their own health, energy or readiness from the fighter at speed; the only energy readout found is the corner plate. |
| A-ENERGY-08 | S | minor |  |  | not started |  | The HUD's power pip is computed at 25 per tier while the data's thresholds are 35, 65 and 100, so it reads full before a transformation is ready. |

**vfx** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-RENDER-13 | S | minor |  |  | not started |  | The zip and press effects draw marks on and round the fighters (a charge ring, a diamond, a double ring, a squeezing ring with brackets, a ring on the striking hand),… |

**world-environment** (5)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-WORLD-03 | M | major | GW2 |  | not started |  | Terrain step 2 (no shafts, settling, the record list) is built and parked but not on main, held because the camera's chase check failed 4 of 130 rows with it; the jolt… |
| A-WORLD-04 | S | major | GW2 |  | not started |  | Any ground dug below the shore line reads as sea at once, wherever it is, because the sea is derived from ground height with no source test; the fix (the flood switch)… |
| A-WORLD-06 | S | major |  | A-WORLD-03 | reported | ee2cf459 (World: crater tiers) — An A3 row reported early (EP status 5, Sat 14 Nov 05:50). | X-14's three times the crater width at the top tier is not met for the same blow and no check asserts any ratio: an impact gains 25% energy a tier (1.32 times the width… |
| A-WORLD-07 | L | major | GW2 | A-WORLD-03 | not started |  | A skid trench on the planet is cut at one fixed half width of 32 units (about one body height across) at every power, so the mark a slide leaves does not grow with tier. |
| A-WORLD-10 | L | major | GW2 |  | reported | 5263c1a6 (World: wall-hold, committed locally) — Changed 21 Dec: replaced by the hard-hit rule (through, bounce or land by force; ADR 0015); built, off on main (bb8f21a64, 544b89802, 446c403a7). Earlier: An A3 row reported early (EP status 3, Sat 14 Nov 03:50); the destruction plan came with it. | A body that hits a building or an outcrop still bounces back like a ping-pong ball, which Orb reported on three dates; the settings that would hold it are one switch row… |

**Added since the path, outside the register** (6 items; they have no register row, so they are listed apart and not counted in the 27 rows above). Each shows its own state.

| Item | Owner | What | Status | Evidence | Where it came from |
| --- | --- | --- | --- | --- | --- |
| ADD-A3-01 | game-design | Heavy charges too easy to interrupt. Orb: "charging up a heavy or a right stick attack was way too easy to interrupt. these interruptions need rebalancing so spacing and timing becomes more important." Built for B and on in Orb's builds since 30 November; the right stick's half open; not yet judged by Orb. | reported | docs/design/rulings-2026-12-13.md section 1; qa/known-bugs.md PR-006 | Orb, 27 November (docs/ep/vision.md) |
| ADD-A3-02 | controls; encounter | Choosing your target from the sticks. Orb: "perhaps clicking the right or left sticks could cycle through targeting enemies, or target the nearest enemy, or toggle auto targeting, or all three". | not started | docs/ep/vision.md (Orb, 18 December) | Orb, 18 December |
| ADD-A3-03 | simulation; encounter, netcode | Buildings collide. Orb: "I WANT BUILDINGS TO HAVE COLLISIONS." | briefed | docs/design/rulings-2026-12-19.md (ADR 0015); parked work under docs/*/pending/ | Orb, 19 December (docs/ep/vision.md) |
| ADD-A3-04 | Game Design, Combat | Beam struggles re-cut: straight, head-on and dramatic. | reported | 418dc2825 (design; nothing built). Waits on Orb's pick on the clash toy | docs/ep/vision.md, 21 December |
| ADD-A3-05 | Game Design | A pass over game speed. | not started |  | docs/ep/vision.md, 21 December |
| ADD-A3-06 | World, Encounter, Rendering | A planet with a history and ground that breaks like it; the throw first. | briefed | docs/ep/week-plan-2026-12-22.md (parts parked, off) | docs/ep/vision.md, 21 December |

## A4. Horde, teams, your own planet, the whole fighter — 19 rows

**animation** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-ANIM-03 | S | minor |  |  | not started |  | The animation coverage table is of 2026-10-03, was built from Combat's then-parked files, still marks 180 of 228 rows parked, and its check runs in no gate. |

**art** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-ANIM-01 | M | major |  | A-COMBAT-06 | not started |  | A transformation changes only the aura: both fighters play the same three placeholder poses for every form and no body look is keyed to a form. |
| A-ANIM-02 | S | major |  |  | not started | Waiting on Orb (question 1: is two-on-two in alpha). | In a 2v2 the two copies of each fighter are drawn identically, and the mirror match is held off for the same missing second colour. |

**combat-choreography** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-COMBAT-04 | XL | blocker | GW3 | A-COMBAT-02 A-ENERGY-01 | not started |  | The move table is incomplete for both fighters: 18 of 101 cells have no outcome, 65 reach the same entry as another cell, and the LB, LT and RT rows of the face buttons… |

**controls-feel** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-CONTROLS-01 | M | major |  |  | not started | Waiting on Orb (question 1: is two-on-two in alpha). | Couch 2v2 with four pads cannot be played: the input hub holds two human slots per PC and every pad routine loops over two. |

**encounter-systems** (4)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-AI-01 | L | blocker | GW3 | A-MODES-02 | reported | 6541773fa — The horde's director side landed in window 9 (6541773fa, with 79cd309e9 for the lunge and step-in), switched off on main. Not yet played by Orb. | There is no computer control for many weak enemies: henchmen are paper only, the one-versus-many director (the ring) is parked and not on main, and a match holds five… |
| A-AI-06 (nice) | M | major | GW3 |  | not started |  | The computer never throws a right-stick strike, the main attack of Orb's scheme: the only right-stick input the computer writes is the beam's hold. |
| A-AI-08 | M | major | GW3 | A-MODES-03 | not started | Waiting on Orb (question 1: is two-on-two in alpha). | There is no computer ally: the only 2v2 line-up puts both computers on the enemy team, and no menu or host can start a match with a computer on a human's side. |
| A-AI-09 | S | minor | GW3 |  | not started |  | The computer's level is one value for the whole match, not one per fighter, so an ally weaker or stronger than the enemy, or graded enemies, cannot be set. |

**game-design** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-COMBAT-06 | L | major | GW3 | A-ENERGY-01 | not started |  | Transformations are the shared three-tier ladder for both fighters: the Protagonist's own forms are switched off, the rival has none, and the only per-tier look is an… |
| A-MODES-02 | XL | blocker | GW3 |  | briefed | 2b5961254 (first size, off on main) — A4 work started early. Window 9 landed the horde's first size on main behind one switch, off (2b5961254 to 2c8af7532; CI green on fdc0ed4dc): three weak fighters at a time, with director, camera, UI, sounds, effects, poses and strikes, and Pile-On for two over the network (2c8af7532). Rules b3aec583; Legal RL-378 to RL-380 and RL-382. Orb has a private LAN horde build (fdc0ed4d) and has not judged it. This is the first size, not the whole mode, so the row stays briefed. Window 9b: the camera keeps the pack and both seats in the picture (ec49f7801), cards and barks are for the two players only (8e27bc400), and two against two over the network keeps the horde off (182f08bab). 10 December: every Pile-On body now gets its flee and well state (6e4c8a93f, checked in CI, a0dbaa3d1) and the weakest enemy is a little tougher (ae0b38aa7, 9ab7c1548, 560c69cc2). The sprint's other Pile-On work is ADD-A2-06 to 11 and 15 to 20. 11 December: tougher, fewer enemies (127b4da39), weak enemies no longer turn the ring (27e16eb70, 51729ab49), a felling thud (01005e31a) and reel poses (f7f7f1871); QA's read of that cut found no regression and three Medium targets missed (7eb402b27). | The co-op horde mode does not exist: there is no horde design page, the henchmen page says it is paper only, and the sim's many-body match holds at most five bodies with… |

**netcode-online** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-NET-06 | S | minor |  |  | not started | Waiting on Orb (question 1: is two-on-two in alpha). | LAN 2v2 has been played on two real PCs only in its team form and only on the 2026-11-07 build; the apart form has no real two-PC record on any build. |

**qa-balance** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-QA-06 | M | major |  | A-MODES-02 | not started | Waiting on Orb (question 1: is two-on-two in alpha). The horde part stands. | QA has no script or band for team play or the horde, though the balance page sets 45 to 55% for every 2v2 team. |

**rendering-techart** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-MODES-03 | L | blocker |  | A-CONTROLS-01 A-MODES-01 | not started | Waiting on Orb (question 1: is two-on-two in alpha). | Couch 2v2 cannot be started: the game's host only ever starts a two-body match, the input hub has two player slots, and the only code that asks the sim for two fights is… |
| A-MODES-09 | L | major |  |  | not started | Waiting on Orb (question 1: is two-on-two in alpha). | LAN 2v2 exists only as two humans, one on each PC, against two computer fighters, and each screen shows only its own fight; the owner reported never seeing all four… |

**simulation-engine** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-CODE-05 | L | major | GW3 |  | not started |  | Adding a third fighter needs code today: 365 places in shipped code name exactly two fighters, and per-fighter look tables sit in render and UI code keyed by fighter id. |
| A-COMBAT-12 | S | minor | GW3 |  | not started |  | A live transformation blocks new exchanges but damage has no transformation guard, so 'respected' is not proven for shots already in flight. |

**world-environment** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-WORLD-02 | L | blocker | GW3 | A-WORLD-01 | briefed | d462a819b (first slice, off on main) — Changed 21 Dec: the game's generator with the host choosing details; preview options follow once Orb likes them. Earlier: A4 work started early. The planet dials are ruled (five steps, plain words, a town in reach at every step). The setup screen and the rest of the row are not built. 7 December: window 9 landed the dials' first slice, switched off (d462a819b; Rendering 0bb1e3cd8). | Custom planet setup has nothing under it: the generator takes a seed only, the planet's size is a constant, and city count, climate and water are fixed numbers in data… |
| A-WORLD-09 | S | major |  |  | not started |  | The planet hash comparison X-11 asks for is not a check: the fingerprint tool prints lines with no verdict and is left out of CI, CI runs on Linux only, and no… |

**Added since the path, outside the register** (3 items; they have no register row, so they are listed apart and not counted in the 19 rows above). Each shows its own state.

| Item | Owner | What | Status | Evidence | Where it came from |
| --- | --- | --- | --- | --- | --- |
| ADD-A4-01 | stand-in leads; VFX, UI | The look lane: aura and energy you shape in the game. A Style screen with the energy toy's aura controls for both fighters, everything unlocked, kept between sessions, and the beam taking the look's colour and pattern. The character creator stays a toy through the alpha. | not started | docs/ep/proposals/alpha-from-orbs-chair.md (section 3); docs/ep/proposals/look-profile-spec.md section 9 (items L1 to L8, L14 in the look lane); the stand-in's page is docs/ep/proposals/style-screen-alpha.md (second cut e369c248c, with VFX's read, docs/vfx/style-catalogue-read.md, fc3425ef0), a proposal only | EP ruling, 9 December (the look lane goes into A4); Orb, 27 and 28 November: all unlocked for the alpha |
| ADD-A4-02 | camera; ui | The picture-in-picture strip. Orb: "a thin, wide strip-shaped cut-in PiP at the edge of the screen when a knockback happens, or a voice line occurs", low priority. | not started | docs/ep/proposals/pile-on-feel.md (a plan only) | Orb, 10 December (docs/ep/vision.md) |
| ADD-A4-03 | Game Design, Encounter | Co-op attacks (the beam at a flying enemy first; the rest after alpha, by the stand-in's guess). | reported | 027601121 (design; nothing built) | docs/ep/vision.md, 21 December |

## A5. A newcomer on a Deck, alone; the last numbers settle — 16 rows

**audio-music** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-AUDIO-02 | M | major |  |  | not started |  | No sound exists for a building being damaged or collapsing, bystanders scattering, the gravity well, or any menu action, and the fight has no ambience or music bed in… |

**community-marketing** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-MARKET-08 | S | minor |  |  | not started | Changed 21 Dec: no browser version (ADR 0016). | The marketing plan predates Orb's Alpha definition: it stages a public browser build and public itch.io page, advises against Discord, still holds clips for the old… |

**game-design** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-AI-02 | S | major | GW4 |  | not started |  | Easy is too hard for a scripted player using Orb's scheme: it won 19 of 40 (47.5%) on the tree that became the played build, against Game Design's band of at least 70%… |
| A-QA-05 | M | major | GW4 |  | not started |  | A right-stick-only pad loses almost every match in QA's latest reads: 0 of 60 against Medium on 2026-11-07 and 2 of 30 against Easy on the kept build of 2026-11-02. |

**legal-ip** (1)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-TEXT-04 (nice) | S | minor |  |  | not started |  | The title is shown and stamped as plain "Orb Combat EX" with no working-title mark, while Legal's page says the visible heading may keep "(working title)" until the… |

**qa-balance** (2)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-QA-01 | S | blocker |  | A-LEGAL-05 A-TOOLS-02 A-TOOLS-05 | not started |  | No tester guide, tester checklist, Deck checklist or playtest protocol exists: nothing tells a tester how to get a key, install on a Steam Deck, update, what to try, or… |
| A-QA-08 | S | minor | GW4 |  | not started |  | Match length is not measured on the current build against the 6 to 8 minute target; Orb's one finished match on 6a30b4c9 ran 19,388 ticks, about 5.4 minutes. |

**rendering-techart** (3)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-RENDER-05 | S | major |  |  | not started |  | The Settings screen offers 'Effects quality' (auto, high, medium, low) but no game code reads the choice, so changing it does nothing. |
| A-RENDER-06 | L | major |  |  | not started | Changed 21 Dec: today's picture is the low setting (ADR 0016); a richer one may follow. | The quality range Orb asked for (performance to maximum) is a paper ladder and a research prototype: the game has no level picker, no Steam Deck default level, and an… |
| A-WORLD-05 | L | major |  | A-WORLD-03 | not started |  | The ground drawn is not the ground stood on: the tile ground draws only the 16 nearest crater bowls, and the plan records that planet trenches and beam scars are not… |

**tools-pipeline** (3)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-MARKET-05 | S | minor |  |  | not started |  | Footage is made at 960 by 540, shrunk to 480 wide at 12 pictures a second, as GIF or browser-recorded WebM with no MP4, below what the project's own Steam note asks of… |
| A-MARKET-06 | S | minor |  |  | not started |  | The clips shared so far were staged on a private test copy with behaviour the game does not have (both at top power, a beam on a button, changed speeds, a scratch-only… |
| A-SAVES-08 (nice) | S | minor |  |  | not started |  | Where the game keeps its files is written nowhere a tester would read, and the folder is the engine default named after the working title, so a change of title would… |

**ui-ux** (3)

| Row | Size | Severity | Window | Needs | Status | Evidence | What it is |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-TEXT-03 | S | minor |  |  | not started |  | The how-to card names keyboard keys to a pad player: its corner hint reads "Enter: next Esc: close" whenever touch is off, and its reopen line says "the pause menu or… |
| A-UI-05 | S | major |  |  | not started |  | The Rail's match-over screen is a full-height panel over the left 30% of the screen, which is where player one's plate, portrait and spoken lines sit; no still of it is… |
| A-UI-08 | S | major |  |  | not started |  | How to play's Reading the fight page describes things the minimal HUD no longer draws (a ring that flashes on a hurt body, finishing-move rings, the planet strip, a box… |

## A6. The Alpha candidate, frozen — 0 rows

_No register row closes here._

**Added since the path, outside the register** (4 items; they have no register row, so they are listed apart and not counted in the 0 rows above). Each shows its own state.

| Item | Owner | What | Status | Evidence | Where it came from |
| --- | --- | --- | --- | --- | --- |
| ADD-A6-01 | game-design | To be specified, after the alpha unless Orb says otherwise: the player picks how the match ends. Orb: "the player should be in charge of choosing which finisher to end the game with. a player could also end the game with an attack that is not a finisher." | not started | docs/ep/vision.md (Orb, 29 November) | Orb, 29 November; the stand-in's second cut |
| ADD-A6-02 | game-design | Deferred past the alpha: your own fighter in the game. Orb, asked which "character creator" they meant: "Own moves too". And: "I want a custom character toy that unifies these systems." | not started | docs/ep/vision.md (Orb, 29 November); the toy only; ADD-A4-01 says the creator stays a toy through the alpha | Orb, 29 and 30 November |
| ADD-A6-03 | game-design | Deferred with ADD-A6-02, the creator's asks. Grabs: "your character could flourish with grab attacks in their own unique way, multiple types of grab attacks per character". Mines and energy specialty: "the player could learn many techniques to subtly alter the behavior, like unlocking a homing ability, or making it more explosive, or causing it to break apart into many smaller blasts". Transformations: "the transformation should have a custom cosmetic system as well"; "not my final call here but the first time a player plays through a campaign they should not be able to transform". Hair: "each hairstyle the player can pick for their character should have its own set of customization options, and it should have some changed attributes as the character transforms". Size: "it would be cool if a player could seek out upgrades to their character size that each transformation attains". | not started | docs/ep/vision.md (Orb, 29 and 30 November); tried only in the character toy | Orb, 29 and 30 November |
| ADD-A6-04 | game-design | Deferred to campaign events, after the alpha: cities, civilians and scrap inside the story. Orb: "these elements should definitely be reworked and shuffled back into the game when we start working on in-game events and different levels accessible in the campaign mode." | not started | docs/ep/vision.md (Orb, 18 December); ADR 0014 | Orb, 18 December |
