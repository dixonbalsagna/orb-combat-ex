# Sprint A2: from GW1c's landing to a safe package in two friends' hands

- **Who:** Orb's stand-in, as review specialist.
- **When:** 2026-11-25, about 19:20, against main at 20a483d8, with GW1c (medium only, 29 pieces) in the EP's final gate.
- **For:** the EP, on Orb's words of today: "lets get going, I want that first alpha version" and "ok, keep working full power on the alpha build" (`docs/ep/vision.md:1913`, `:1919`).
- **Base:** `docs/ep/reviews/path-to-alpha-1.md` (23 November), brought up to date. A2's goal and exit rows are the audit's (`docs/ep/alpha/audit-2026-11-13/04-path-to-alpha.md:135-177`, read under its rules at `:16-38`).
- **Standing:** a recommendation. Nothing here is decided, and every item marked for Orb is Orb's.

## The short version

1. **A1 stands at 16 of 44 exit parts today and 21 when GW1c lands,** if five records are taken on the landing commit. Of the 23 left, 5 close on one click from Orb, 11 are session work that can start now, 2 are QA's after the landing, and 5 are the planet line, which waits on big and then small.
2. **Small is A1's long pole, and it should not hold up the friends.** The friends' build can be medium only; big and small reach them later as updates. That is one plain question for Orb, asked when the package is near, not now.
3. **A2's long pole is the tester-safety readings** (Legal's gates G4, G5 and G21; the EP holds the detail). Everything else in A2 is small or medium and most of it can start today.
4. **Settle the picture early.** Anything that changes what play looks like (Camera's fixes, Orb's answer on splitting sooner, the three picture faults) should land before the readings that count are taken. Otherwise they are taken twice. So Orb should see split-sooner in play within days, not after the package work.
5. **Camera and Tools are the two bottlenecks.** Camera holds the safety safeguards, big's return and all of Orb's split-screen asks. Tools holds the packaging chain and every capture. The order below is built round those two.
6. **Four of Orb's steps have no page of their own yet** (the report server, the Deck friends, the one click, the store page sitting). Two of them, the friends and the server, are the longest waits on the path and need no build. They can go to Orb today.

**A rough size, not a promise.** A2 was priced at 34M tokens and two to four weeks; perhaps 4M of it has landed already. If the safety readings pass on the first or second try, a candidate is possible in the second week of December and the friends' evening in the week after. The holidays sit right behind that.

## 1. A1's remaining exit rows after GW1c, in order

**At the landing (5 parts close, one record each, all on the landing commit):**

| Record | Who |
| :--- | :--- |
| The CI build run for Windows and Linux, saved | Tools |
| The build numbered (`tools/version.json` still reads build 0) and its changelog entry; Orb reads the players' line before it is used | Tools, EP |
| The mode test, one result per mode on Windows and on Linux. Today's Windows results sit in a park folder under an older commit, and Linux has none saved | Tools |
| The golden's passing run on Windows (the EP's gate) and on Linux (CI) | Simulation, EP |
| Camera's own chase check on the landed tree. Only World's run exists | Camera |

**After the landing (23 parts), in the order I would do them:**

| # | What | Parts | Owner | Size | Waits on |
| ---: | :--- | ---: | :--- | :--- | :--- |
| 1 | **Orb's one click** on the numbered GW1c build: version number on screen, frame record, loading times, stills of every menu, the mode list and fighter pick and Quit seen in the real game | 5 | Orb; Tools, Performance, UI read it | S | The numbered build; a quiet window |
| 2 | **The session batch,** none of it needing Orb or the landing: closing lines on trials S3, S4 and S5 (3); one backlog adopted; the working folder committed or ignored; the pin register; the switch table cut down; the button-press probe landed; the transformation probe built (nothing exists yet) | 9 | EP, Production; Encounter, Combat, Tools; Controls; QA with Simulation | 6 S, 3 M | Nothing |
| 3 | **"Saved by a different version" shown in the game.** The sentence has a writer and check rows, but nothing in the game calls it (`ui/widgets/ui_feedback.gd:94` has no caller outside the check). A call site, or the EP's ruling that the check row is enough | 1 | UI, Simulation | S | Nothing |
| 4 | **The picture comparison with 9 November,** on cb8d7934 where it is true. Never made | 1 | Camera, Rendering, VFX; Tools' launcher | S | Nothing |
| 5 | **QA's difficulty reading** on the landed build's packed data, three levels, full sample. Two cells are left for Orb's own hands | 2 | QA; Orb plays | M | The landing; Orb's play |
| 6 | **Big's window:** Camera's door fixes (parts 1 and 2) landed, big's look taken, big measured, and the six items under "Before any size is un-hidden" in `GW1c-medium-prelanding.md` | part of 4 | Camera, World, Simulation, Rendering, UI | M + M | Job 2 of the A2 list |
| 7 | **Feet within 8 units of the drawn ground.** The feet park is not in GW1c and was last cut on 14 November | 1 | Rendering | M | Its re-cut on the landed tree |
| 8 | **Small's window,** the long pole: the ground-marks fix finished (its park is still a draft), a new fix for crater rims in the foreground in place of the one withdrawn, and a camera answer in place of door-holds part 3, which failed Game Design's condition twice. Then a second click from Orb for small and big | rest of 4 | Rendering, Camera; Orb | L | Rows 6 and 7 |

Two notes for the EP:
- Camera's page for the door fixes cites a record folder that is not on disk (`docs/camera/runs/54474b97/gw1c-door-holds-12/`). Its proof is unconfirmed until that folder is saved.
- The tracker is behind: `docs/production/status.json` has nothing from 25 November and line 418 still reads "Five selectable planet sizes".

## 2. A2's jobs, ranked

Sizes: S about 0.25M tokens, M 1.2M, L 4M, XL 8M. **Now** means it can start today beside the others.

| # | Job | Owner | Size | Starts | What it unblocks |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 1 | **Land GW1c and take the five records above** | EP; Tools, Simulation, Camera | M | In the gate | The commit everything else is measured on; Orb's next build |
| 2 | **Camera's picture window.** The parked safeguards un-paused (`docs/camera/pending/cd04`, paused at the EP's word); the door fixes, parts 1 and 2; a switch in Orb's build only that splits the screen sooner, so Orb can compare both in play | Camera; Rendering for the sky change and the blast at a join | M | Re-cut now; lands straight after 1 | The first fixes for job 3; three of Orb's four split-screen asks; big's return |
| 3 | **The tester-safety readings.** The measuring chain as one command on the round planet; each reading over the line given a cause and a fix; a passing reading on the candidate; then the reading on the desktop package itself, by the method Legal rules on | Tools, then Camera, VFX, Rendering; Legal | XL | Method now; the reading that counts after job 2 | Gates G4, G5, G21. The longest pole |
| 4 | **The package chain.** The testers' details file and the check that refuses a package while the report-channel line is a placeholder (neither exists: no `tools/site-tester.json`, no check in `tools/desktop-package.mjs`); the upload script and one-step roll-back (planned only: no `tools/store/`); then the rehearsal on a spare page | Tools | S + M + S | Check and script now; rehearsal after Orb's store sitting | G9; X-30 and X-31 |
| 5 | **The two-hour soak, in CI,** Windows and Linux, memory growth recorded. No script exists yet | QA; Tools reviews the workflow | M | Now | X-25. Takes no time on this PC |
| 6 | **The one-press bench** a friend runs on a Deck | Performance | M | Now | X-24, X-26; decides whether "30 held, 40 as the aim" stands |
| 7 | **UI's package batch.** The report panel reachable with the pad; settings surviving a real restart; the AI line on the first screen; the sheet of about 150 lines for Orb to mark. Then the parked "a controller feels best" line lands | UI; Legal for the AI line's words | 4 S | Now; the parked line after 1 | X-21, X-20, Orb's reading |
| 8 | **The tester guide, the one-page sheet and the final note.** The sheet carries one row a person has to prove: pause, then close the game from the menu, on a real Deck | QA, Legal | S | Now | X-18, X-19, G9, G14 |
| 9 | **The friends' sound set:** a quiet background bed, building and menu sounds, loudness, a sheet for Orb's ten-minute listen. No music | Audio; UI for the menu sound calls | about 2M | Started | Orb's listen; Orb's "modern and accommodating" |
| 10 | **The three unexplained picture faults:** a still, a cause and an owner each, or "cannot reproduce" with the replay named | Rendering | M | Now | An A2 exit row. Any fix that changes the picture lands before job 3's reading |
| 11 | **The accessibility checklist,** then its record on the candidate | Accessibility | S | Now | G20 |
| 12 | **Legal's gate page brought up to date and the candidate's record folder laid out.** The page's lines for G5, G13 and G22 date from 13 November; the report scan and the file screen have been built since | Legal, EP | S | Now | X-02; no gate found red on candidate day |
| 13 | **The two-pad checklist run and signed** | Controls; Orb and Orb 2 play it | S | After 1 | X-07 |
| 14 | **The shot list as one data file** and its first archive entry | Community, Tools | S | Now | X-34 |
| 15 | **The candidate:** one commit, all 22 gates green, a saved record for each. About 0.6M for each re-run | EP, Legal, Tools | M | After 1 to 13 | Orb's one line |
| 16 | **Orb's line, the upload, the keys, the friends' evening** | Orb | waiting | After 15 and Orb's sittings | The package in two friends' hands |

**In parallel today:** 3 (the method), 4 (check and script), 5, 6, 7, 8, 9, 10, 11, 12 and 14, with rows 2, 3 and 4 of A1's list. These are mostly code and pages, so they share the PC as long as short gates keep to three Godot processes.

**Orders that are easy to miss:**
- **Camera's queue:** the safeguards first, then the split-sooner switch (Orb is waiting to see it), then the door fixes, then the zoom jumps.
- **Zoom jumps have no fix parked for the ordinary look.** The door fixes remove the step at a join; the rest is new work: play back Orb's latest saved match, find each jump, then decide. Camera, about M.
- **"Losing a fighter"** is partly in GW1c (the falling player stays in frame) and partly Orb's own answer on the split line.
- **Splitting sooner is a number in code** (`render/camera/camera_params.gd:7`), not a data switch. A friend of Orb's once asked for the opposite, a later split (`docs/ep/vision.md:237`), so the build should let Orb try both.
- **The report server comes before any outside package,** and the store sitting before the rehearsal.

## 2a. Where each job stands (8 December, after window 9b, main a848efd63)

Kept by Production Operations from the git log and the pages the commits name. Nothing was run. 10 jobs done, 4 in progress, 2 not started. "Done" means the job's own work is in; a candidate record or Orb's step may still be owed.

| # | State | Owner, park | Where it stands |
| ---: | :--- | :--- | :--- |
| 1 | done | EP; Tools, Simulation, Camera | GW1c landed, build 0.1.1 (ac4ba152); all five records seen (0c87f354, c741c4ec; Camera's chase record 9ebfb9c7, taken on e3050aa0, not the landing commit). That record had one chain row failing with switches on; chase-keep-up fixed it (161fa537: 258 checks pass with switches on, docs/camera/runs/chase-keep-up-cam). Golden windows 2 and 3 have landed on top (af3c46a8, f7444032). |
| 2 | done | Camera; Rendering | split setting, safeguards, door fixes (0e3b7db3, fbf33d4c); zoom jumps (f13134c8). Orb has not said which split they want. |
| 3 | in progress | Tools; Camera, VFX, Rendering, Legal; no park | no passing reading; the longest job. Pass line restated (RL-318). The reduced-mode baseline reads 4 pass, 18 fail of 22 clips (e8a6cd2c). One whole match on the Linux program, drawn by software at 1280 by 800, reads 4 / 5.5 / 4.5 in locked Reduce mode, over the limits; it is not a G21 record (db3f3c5b, 3c783a0f); its worst stretch is traced (f35baaa5, 130cc30d). A pattern read is added to G4 and per-pixel counting kept; the smooth-motion set-aside is not adopted (2b52e5a4, 06e6f371). A saved match can now be read in the web build (3c7752c6). Tone, night-floor, near-sink, cap-every and crater-bowl trials adopted nothing (b3fb9f54, 6922dd4b, f6b78443, 9ae87f2f, 1c9ff07f). 2 December: a by-hand job records the exported Linux program's own computer match on a hidden display in locked Reduce mode (a358d76d, b059dfb1; first record f2eff4fb, 0e3db33d). It keeps a record only, no frame or clip; it is not a flash reading and not G21's record. Window 4 is on main (golden 913f3587), so the picture a reading sees has changed. Tools' first cut of a G4 plan reads 14 of 22 clips on 704a169f, with 27 of 28 over-limit stretches driven by the camera (b22dfc09). Not a passing reading. Legal, 3 December (RL-358, d634db1a): a candidate with Reduce flashing locked on is read for G4 in that mode alone, 42 locked-mode clips rather than 84; any other candidate is read in both modes, outright, on the same limits. After s473, all 42 locked-mode clips are read: 15 pass, 27 are over (3c814812); still red. The release check's one-mode record for a locked build is on main (63e088a9). Window 5 (s476) changed the picture and the fights, so the 15 pass / 27 over count describes the picture before it. 6 December: a fresh read of the 42 locked-mode clips on d493a7f1 (window 6): 24 pass, 14 fail, 4 over (6e88d660); still red. Tools bisected the collapse step to the window 5 landing, a match change and not a camera fault (df3e87a3, c73c0cc1). 9 December: Tools' read on 86d0af0cb (b2f45a591) and a second read on 5bbc5529c (8a36c8644): 22 of 42 locked-mode clips read, 8 pass, 13 fail, 1 over; 6 newly pass, none newly fail; the other 20 were not read (stopped for Orb's LAN test), so it is not a sample and G4 cannot be called on it; not like for like, since the golden moved with window 10. Camera's queue read finds no lever that passes (5806fbb96) and its target frame re-read adds no stretch (4ddaafce8). Still red. 10 December: all 42 locked-mode clips read on 8a36c8644: 19 pass, 20 fail, 3 over (175bbf1f2); window 10's higher start makes 39 of them new fights. The fair rebake, not the calm rebuild, moved the transform clip's reading, 3.5 to 4, failing either way (84c7f256f; Rendering's note bf179f558). Still red. Waiting on Orb's co-op test: Rendering's A-on transform capture and knob A. |
| 4 | in progress | Tools; no park | testers' words, refusals, upload and roll-back landed (2d2153a8, 186aa252, b154aea2); packed developer keys are now refused (89794311); report words updated (1ef4f649). An added override.cfg, extra .pck or unlisted file in the folder is refused (e9c6db34, RL-320). The same refusal for a file put in the zip or tar beside the folder landed in window 4 (0ab6d5e8). Left: the words file leaves draft on Orb's recorded yes; Orb's report-channel line; Orb's recorded approval; no package built for real; rehearsal waits on Orb's store sitting. |
| 5 | done | QA; Tools | two-hour soaks pass on Windows and Linux (7570ccd6, 68d5b9f3). |
| 6 | done | Performance; Legal | kit built (02142700, 7d098f87, f76bfa21); Linux headless self-test passed (CI run 46509842344 on 9c2cce86). Cleared on conditions (RL-319): the first look on a real screen is in Orb's homework and comes before any friend gets it. No Deck run yet. Beam width costs +3.8 ms on the heaviest flight frame on the built-in Radeon, against a budget of 1.0 (60e9f174); the Linux self-test is on record (d4fa3ddf). 2 December: with VFX's cut the added cost reads +2.16 ms (1cdfe064); with VFX's two steps +0.46 ms, inside budget, provisional (fe559f74). Both were measured on parked work, not on main. Window 4 landed on 2 December; no cost reading on main after it is cited here. 3 December quiet window, on dc7f4253: the aura adds 0.31 ms, but the beam-width fixes are not on main, so the heavy flight frame there reads +4.12 ms against 1.0 (84f2563a). |
| 7 | done | UI; Legal | report panel by pad, settings after a restart, AI line (9742bb85, e3f6abbe); full screen at start (56de8b10). Orb's marks on the words are owed. Window 4: settings survive a real restart of the built programs (4836f843, 408bb7cd; X-20); SAVE REPORT writes the zip, with Legal's words (9454fe81, 525882c4). |
| 8 | in progress | Legal, QA; no park | tester guide and sheet written (c8dd139e, 01d413dd, f3f4b1a8); rows and words ruled (RL-321 to 323); AI line names sound and music (RL-325). The tester sheet carries RL-356's three lines and Legal's 'not yet checked' line before play (1fc02300, 022439dd) and the four person-only rows A1 to A4 (257e51d6). Left: the note and guide read by Orb, and the guide by Legal; a report saved from the first testers' package. |
| 9 | done | Audio; UI | sound set and menu sounds (7bfbfe6a, 7fe2ed9b). Orb's ten-minute listen is owed. |
| 10 | done | Rendering; World | each of the three faults has a still, a cause and an owner (0b5dd7a6): the sinking feet are fixed; the crater humps are World's flatten switch; the black line is the split divider. QA marks PR-012, PR-027 and PR-048 fixed (7589777d, acba524d), for Orb to confirm in play. A floating cube and slab were the near-line rule leaving a tower's crown (7758769a) and are gone on screen (bec66b2c). Window 5 turned the flatten switch on (ee68d8b3, 295273da; golden 3c6ba52a); PR-049 is QA's and stays open until QA re-reads it. |
| 11 | done | Accessibility | checklist (50b61ddf), first fixes (23d32119), captions (54bda7af); re-marked at 54bda7af (961958bf): 33 pass, 1 fail (C8), 5 missing, 9 unproven, 1 not applicable. Its record on a candidate belongs to job 15. 2 December: re-marked at 8d7dbf54, 50 rows: 38 pass, 3 fail (C8, C13, V5), 2 missing (H7, U4), 4 unproven, 3 not applicable. Legal set the friends' baseline (RL-356, 1cd3e453) and Accessibility signed C13, H7 and U4 as waiting, said before play (0e1dd995); the EP's agreement is to be recorded. C8 and V5 must be on main before a package is cut. Window 4 landed the C8 and V5 fixes (dbf09499, 0949300a). The checklist has not been re-marked since, so the counts above are still the record. 3 December: re-marked at 30f9c097 (a1027f0d): 40 pass, 1 fail (C13), 2 missing (H7, U4), 4 unproven, 3 not applicable; C8 and V5 pass; the EP agrees the friends' package terms. The candidate's own package still needs its marking. |
| 12 | done | Legal, EP | gate page's G20 row current to 2 December (1cd3e453); the rest as of 1 December (G4's pattern read RL-328; G20 row level with the checklist 62d2dde1); record folder laid out (docs/legal/runs/next-candidate). 4 December: G20's row moved to waiting only on the candidate's record (1d60d6de). |
| 13 | in progress | Controls done; Orb and Orb 2 to run; no park | checklist and headless pre-check 39 of 39 (f9cf7911). Not yet run by two people. |
| 14 | done | Community, Tools | shot list and first archive entry (86d59e1a, 0e253033); owner, mode and scene added (8e708c52); the shot-list check is in CI (89794311). A shot whose replay no longer plays now has a rule and a check (9df3d1eb, 6262c80b). |
| 15 | not started | EP, Legal, Tools | waits on the jobs above. Tools ran a rehearsal of the candidate steps on d493a7f1, which is not the candidate: 7 gates pass, G4 fails, the rest are blocked with named next steps (dc26466f; its CI runs read, 15d4694c). |
| 16 | not started | Orb | after the candidate and Orb's sittings. |

*Note, 2 December, main 4f0566b6.* Window 4 landed (704a169f to 4f0566b6: 54 park commits and the golden 913f3587, certified target 82e639d8). No job changed state: 10 done, 4 in progress, 2 not started. On main with it: the camera fixes (7b324502, dd50a7fc), C8 and V5 (dbf09499, 0949300a), the report zip (9454fe81, 525882c4), the package refusing extra files (0ab6d5e8), the LAN parks (1d3da9db to 4c411fd1), the gravity well (5667569b), the spell fade (a0100b3e), the computer using only player inputs (564eae94, 9704eb9c), the brink-close (f0277833, bc272b9a, ae635612) and the beam stream in the beam trial (b571893c). Rendering's re-read (b0f06caa) closed the two picture faults that window 4 touched, building turns and far streets, on 913f3587; its open-faults page now has no row it marks as blocking the candidate.

**Since, 3 December: s473 landed** (98986b91 to 7dc59822, one commit per park; the EP reports the gate clean apart from known CI-mirror noise and the golden unmoved; CI was still running when this was written). On main with it: the snap set (13795171, 1dc4b9d1, e6ea764d); the well latch (30102284); the brawl pieces (736e4317, ba80e849, e4afb5c7); the lob peak (bb613282); the aura steps (ff2f908a, a5d561f8, 17e77697); the ground read (efdfe26a, 352ef045); the two warm-up parks (ae340199, 115bcc1f); the charge plant, palm chamber, fast settle and beam alert split (d5414372, 5181c0e2, 9f870f82, 9712622f). No job changed state. Still waiting outside main: the land-extra list, the animation chain, the LAN chain and window 5's tree.

**Since, 4 December: s475b landed** (926c4385 to 30da519a; the EP reports the gate clean apart from known CI-mirror noise and the golden unmoved; CI was still running when this was written). It is s475 without the LAN group. On main too: Legal's RL-374 (3a27e1cf) and the G4 plan (3c814812). No job changed state. Held for the next batch, s476, not on main: the LAN group (with the package check, RL-374), two Tools parks (pkg-net-lock, audit-out), window 5 (8 parks and its golden, certified at 4f3536cd) and Simulation's blast cost with World's three grants.

**Since, 4 December: s476 landed** (1d60d6de to 4d920283; window 5 golden, certified target dccd3be8; the EP reports the gate clean apart from known mirror noise, the fixes re-run on the final tree and Tools' flash window-check passing; CI was still queued when this was written). On main with it, all that s475b held: the package network lock under RL-374 and the audit output (fa55de72, d46df9b8, 80a44124); the LAN cards and link (0d6c15ac to 3b488b6a); window 5 (bfaadd72 to 3c6ba52a: arrival clamp, zip fixes, brawl exit, crater flatten on, ground check); the blast cost (a0cea3f8 to 443a8b71); and the gate's own fixes (eb596367, 1f133c35, d9bc1198, 8ed31010, f674af00), among them a camera snap at a split opening and a computer beam fired wide from a stale throw. No job changed state.

**Since, 5 December: s477 landed** (3f01830e..59ddae54, 19 commits; CI green on 59ddae54). From the git log. On main with it: Camera's reduced-mode pan cap and layout calm, the snap-miss pair and the CI line (2b5e4c35 to 44fb8d51, 4607b317); VFX's clash steadying, beam-width cost, carry-on look and wave index (c184b290, 7a4a5fed, f6777d85, 234bfb24); Rendering's burst visits (e35a7748, 334ba01a); Encounter's required brawl exit with Tools' fixture follow-up (1b2c7394, acb36793); Simulation's flatten ceiling, golden unchanged, with Tools' CI line (da243739, 3faf4574); Netcode's trial step (3823c3ca). Gating now as s478, not on main: window 6 (brink act, the rest of the crater flatten, the brawl end cue, bark seeds, Medium perfect 0.35, L4 260 and World's ground-check re-pin; golden 2d3a2e23, as the EP listed it).

**Since, 5 December: window 6 landed** (s478; 59ddae54..d493a7f1, CI green on d493a7f1; golden certified, target 2d3a2e23). From the git log. On main with it: Simulation's brink act and the L4 260 step (3673327c, f080027f, 67c6aa57, fe1ead3f); World's rest of the crater flatten (283f8e69, 7d3673ac); Encounter's brawl end cue, bark seeds and Medium perfect 0.35 (e5af4095, 32cd78d0, c027b93f); Animation's window 6 reach and VFX's window 6 aura (d8e2966f, 7e6ada5c); the golden (9cab61d4). PR-049 (crater humps): QA's last re-read, on 4d920283 before this window, marks it fixed in part; it stays open.

**Since, 6 December: window 7 landed** (dcffd79e). From the git log. On main with it: Game Design's Medium brink hunt (press 2.6, urge 5.0, close 0.15; c35adcbe), Encounter's brink note (33246f2f) and Simulation's window 7 and Tense 1600 records (dcffd79e); no golden step. Also on main: QA re-checked five older bugs, all hold fixed (6c843db1, A-QA-11); Legal's one set of privacy words (2a038fb8, A-LEGAL-12); Tools' list of switches changed since the previous Orb build (7ead0e3d); Tools' rehearsal of the candidate steps (dc26466f, 15d4694c) and fresh G4 read (6e88d660), with the collapse step bisected (df3e87a3, c73c0cc1). No job changed state: 10 done, 4 in progress, 2 not started. **Parked, not on main.** For window 8: touchClear (a clear opening on every planet size), the bounce cap and launch tier, beam detail, Camera's 1280 by 800 fix (A-CAMERA-03), the collapse-spike fix (part of A-PERF-05) and aura trails (landing off). For window 9, A4 work started early: the horde's first size (core, director, camera, UI, sounds, effects, poses, strikes) and the planet dials.

**Since, 7 December: window 8 landed** (6d3f3f712 to 77c7f294e; golden 8759ed65; CI was still running when this was written). On main with it: Medium's computer-only pace, the clear opening, the bounce cap and launches by power tier, the B-send chase ruling, the Beam detail setting under the beam trial, the collapse spike fix, Camera at 1280 by 800 and aura trails at fight size. Open: feet_check --size=big --split fails (Rendering, after window 9); the flood-on trial is queued after window 9 and needs Orb's look; Camera's follow-ups (rush-closing jolt, horde out-of-picture tail). No job changed state: 10 done, 4 in progress, 2 not started. Window 9 (horde and planet dials) is next and waits only on VFX's horde-fx re-cut. Window 8 changed the picture and the fights, so the 24 pass / 14 fail / 4 over count on job 3 describes the picture before it.

**Since, 7 December: window 9 landed** (2b5961254 to 2c8af7532, then aba514809 and fdc0ed4dc; CI green). On main, all switched off: the horde's first size, the planet dials' first slice and Pile-On for two over the network. This is A4 work; no package job changed state: 10 done, 4 in progress, 2 not started. Next is window 9b, the mood window, which Simulation is certifying. Also under way: World's flood-on trial, Encounter's GB-018, Camera's rush-closing jolt then the horde tail, Rendering's tile fill then boot-by-path, and Animation's lead_scan.

**Since, 8 December: window 9b landed** (c229f07f0 to a848efd63; golden 0db715f4; CI green). On main with it: wear per damage 250, the new opening distance, the rush-down cap, GB-018's refund, the horde and camera fixes, the feet fix and the faster boot step (12.4 s to 2.7 s, headless, e20a35e05), and the old-opening pins for the checks, the transform scene among them (0f61490d1). No job changed state: 10 done, 4 in progress, 2 not started. Window 10 has since landed (see below). Job 3's count (24 pass, 14 fail, 4 over) predates windows 8, 9 and 9b; the EP takes the next reading now that 9b is in.

**Since, 9 December: window 10 landed** (f91f9c826 to 6a79e695e; golden ad8cf006). On main with it: the lower fighter starts hovering level with the other (Game Design's ruling C), the shallow band, an air arrival with no dust or rubble and an eased camera, and the docs that rode with it (the 9 December rulings, the friends' build switches, the Style screen proposal and VFX's catalogue read). Not on main: Rendering's fair rebake ordering and the export guard. No job changed state: 10 done, 4 in progress, 2 not started. Encounter's kept-target step 1 (w11) is parked; its second cut waits on Game Design. The next job 3 reading is the EP's.

**Since, 9 December, later: window 11 landed** (main 8c330dffc). On main with it: Tools' export guard, run-time limit and launcher gaps (c0be911de, f0824e807), web parity and the LAN kit exporting with their own temp folder (83b52b84c, 0cd1f1f2d), Rendering's fair rebake (4f1e119bb), three contrast knobs left off (b4b2b314d) and the calm rebuild (56691cac8), the kept target in Pile-On and target spec steps 1 to 3, all switched off, UI's 'No target' and 'New target' words with Legal RL-383, and Game Design's 9 December rulings. Job 3: Camera's queue read on f0824e807 finds no lever that passes (5806fbb96, no park); Rendering's contrast plan says knob A clears 12 of 15 windows and waits on Orb's yes or no. No job changed state: 10 done, 4 in progress, 2 not started.

**Since, 9 December, evening** (to main 8a36c8644). CI: Camera's target frame check now runs in CI (5bbc5529c), after the scripts table's ratchet failed on 8c330dffc. Job 3's second read, on 5bbc5529c: 22 of 42 clips read, 8 pass, 13 fail, 1 over; 6 newly pass, none newly fail; 20 not read; G4 cannot be called on it (8a36c8644). Camera's target frame re-read adds no stretch (4ddaafce8). The EP gate runs the slow-fill feet check at all three sizes (54056c176). No job changed state: 10 done, 4 in progress, 2 not started. Briefed tonight and in progress: Encounter's step 5 hold, Controls' step 4 target actions and tap strength setting, UI's tap strength row, Tools' remaining 20 clips and the switch-on build set, Camera's inputs-drawn pair (ADD-A2-01 to 05 on the tracker).

**Since, 10 December** (to main f4fa342e4). Four of last night's five briefs landed: hold to go, switched off (020c684d0), UI's Target tap row (0c86bc557), Tools' full 42-clip read and the switch-on set (175bbf1f2, b16fc0a3e), and Camera's frame fix, with the frame on in the trial build (5380dc4e1). Controls' tap strength setting landed (93ec8dcec); its D-pad target actions have not. Job 3: 19 pass, 20 fail, 3 over of 42 clips; G4 still red. No job changed state: 10 done, 4 in progress, 2 not started. Waiting on Orb's co-op test this afternoon: Controls' D-pad target actions, the hold-to-go look gate, Netcode's Pile-On trial row, Rendering's A-on transform capture, knob A, Look Profile L3 and combat brief 6.

**Since, 10 to 11 December** (to main 0ca12f322). Orb's co-op test failed on the hosting PC not opening its link; fixed (4007188e1), and Orb has a new network build (4007188e). The hold-to-go look pair passes (2cc19da80). On main: Pile-On bodies' flee and well state (6e4c8a93f), tougher weak enemies (ae0b38aa7), the planet map, off (f482b5110), the Pile-On camera diagnosis (fdbc83d90) and Performance's chase timings (0ca12f322). Pile-On sprint rows on the tracker: ADD-A2-06 camera calm, 07 waves, 08 planet map (landed), 09 shell-scan (reported, parked), 10 network trial row, 11 --lan build mode. Campaign rows: ADD-A2-12 toy, 13 place names, 14 arc lengths (landed as pages and a toy; nothing the game reads). No package job changed state: 10 done, 4 in progress, 2 not started.

**Since, 11 December** (to main 6507ba615; Orb's build cf860eea). Landed: the calm Pile-On camera for one player (2b5cea6c2), tougher and fewer enemies (127b4da39), the grunt's shrug (f3d26a07f), the felling thud and reel poses, the effects speed fix (863fe91c8), the planet map's accessibility fixes and Auto, the network trial check (20e41ead5) and the --lan build mode (df3b236a9). In progress, switched off: roof sends (ADD-A2-15) and fall-flight (ADD-A2-16). QA's Pile-On read (7eb402b27): GB-019 waits on the fall-flight wiring, GB-020 and GB-022 closed, GB-021 waits on a re-read. No package job changed state: 10 done, 4 in progress, 2 not started.

**Since, 11 December, afternoon** (to main e3e708949, which is Orb's build e3e70894, with rooftop smashes, longer-lasting towns and the flurry on; CI green on e3e708949, read by the EP). Built behind switches: roof sends (on in Orb's build e3e70894 through its trial rows) (cap of 10 body-heights below and aside, the fold leaning down, Camera's roof look, Rendering's look pair; the look gate passes, 7c6b95941) and fall-flight, carried through every seat's pictures, sound, camera and screen (877399502, dfa5b22ea); fall-flight is off in the data and is in no build Orb has played, so GB-019's fix (heavies empty the field) is built but untried by Orb. The flurry rule is in and on (8a7130473): a light on a grunt within 12 ticks of the same seat's last light counts half, and the masher is 18 percent faster than mixed play, down from 27 to 39. The Pile-On trial rows carry both roof smashes and longer-lasting towns (e3e708949). GB-019 and GB-023 are built; GB-020 stays landed but open until QA re-reads with the mixed pad (the light-pace fallback waits on that read); GB-021 waits on the same read. The Pile-On switches are still off on main. No package job changed state: 10 done, 4 in progress (3, 4, 8, 13), 2 not started (15, 16). Parks: [pending-parks-2026-12-11.md](../../production/pending-parks-2026-12-11.md) sorts all 584 pending entries against main.

**Since, 13 December** (to main e6109a2bc; CI and the nightlies green, read by the EP; a build for tonight is being made). On in Orb's builds: enemy flight (fall-flight, a new trial row, 525085a05), Medium's lane gap at 125 (c67f2e4cd), the flurry counted press to press (20d3911e8) and rooftop smashes. The calm one-player camera has its two fixes: it no longer moves for a wind-up, and a jump of its aim is eased (c50ed75ef). Two-player Pile-On brawls at 1280 by 720 went from 49.3 to 3.1 percent slow frames (3db1460eb). Player two's plate is fixed (e6109a2bc). Every check script runs or has a recorded reason (ratchet 0, 5001352b5). QA reads GB-019 and GB-020 fixed with flight on; flight is still off on main. Two tester-safety faults are open, both Camera's: GB-024 (two-player calm camera, judged not ready, 3223cf144) and GB-025 (one-player fast flight). In progress: the two-player calm camera and planner cost. No package job changed state: 10 done, 4 in progress, 2 not started. What is left, on one page: [path-to-alpha-2026-12-13.md](../../production/path-to-alpha-2026-12-13.md).

**Gates.** Legal's count is 30 November with G20 moved 4 December (docs/legal/outside-tester-gates.md): 4 green or settled, 10 waiting only on the candidate's record, 1 waiting on Orb's read, 8 red. No candidate exists. The rows below are brought up to main 4d920283.

| State | Gates | Why |
| :--- | :--- | :--- |
| Green or settled | G5, G17, G18, G19 | measuring chain repaired; licence line; title excused; LAN not in the outside package |
| Waiting only on the candidate's own record | G1, G2, G3, G6, G7, G10, G11, G12, G20, G22 | right on main. G3, G6, G7 and G10 need the testers' package. The developer-key check is built (89794311) and the package refuses an added or unlisted file in its folder (e9c6db34), and now in its zip or tar too (0ab6d5e8). G20: 40 pass, 1 fail (C13), 2 missing (H7, U4), 4 unproven at 30f9c097; the required rows pass; the candidate's own package needs its marking (1d60d6de) |
| Written, waiting on Orb's read | G14 | the deletion promise is unanswered too |
| Red: safety readings | G4, G21 | G4 for a locked candidate reads Reduce flashing only, 42 clips (RL-358, d634db1a); all 42 clips read, 15 pass and 27 over (3c814812); no pattern read (RL-328); no flash reading of a desktop file. The desktop capture is a record only (f2eff4fb). Windows 4 and 5 changed the picture; the 42-clip count predates window 5 |
| Red: needs Orb | G8, G15, G16 | approval not asked; no report server; no testers. A second player sends their own adult line (RL-322) |
| Red: needs the package or a played match | G9, G13, G23 | words file still a draft. A real match's report scanned clean (2860c362); Legal has not moved G13. The Linux mode smoke passes on a runner (b5fe5895), which is not G23's first start by a person |

**The critical path to the friends' package, in order (a recommendation).**

1. **Job 3, the safety readings, up to a passing browser reading (G4).** Tools with Camera, VFX and Rendering. First settle which picture changes go in the candidate, or the reading is taken twice. Job 10's fixes go in before it too.
2. **Job 4 with job 8, the testers' package.** Tools; Legal. It needs Orb's read of the words and the report channel, both of which can be done now. G3, G6, G7, G9 and G10 close on it, and G21 cannot start without it.
3. **Job 15, the candidate, with the reading of the desktop file (G21).** Tools, Legal, EP. Then G23 and Orb's yes.

## 3. Orb's own steps

In the order they shorten the path. Each is written the way I would put it to Orb. None has a page of its own in the homework folder yet except where noted.

1. **Ask your friends with Steam Decks.** (No build needed. Can be today.)
   Ask two, and a third as a spare. If you know two more, keep them for later so they meet the finished game fresh. Tell them the first session is 60 to 90 minutes: install it, play two matches, press one button that tests speed, send back two files. They need a free itch.io account to claim their key. Tell the EP only how many said yes. Their names never go in the project.
2. **Make the private report server.** (About 20 minutes. No build needed.)
   A new Discord server, private: no public invite, not listed anywhere, members cannot invite others, one channel for testers. This is where a friend posts their report file. Then answer one question: may we promise a friend that their reports are deleted if they ask? The friends' package cannot be made until this exists. A step-by-step page is still owed to you, with Legal's settings on it.
3. **Play the new build and do the one click.** (About 25 minutes in one sitting, when the EP says the build is ready.)
   Play a match on Easy and one on Medium, and slam someone into the same spot a few times. Then, with nothing else running on the PC, double-click `FIRST-RUN.cmd`. The game opens on its opening notice: read it and press Enter. Then keep your hands off the keyboard and mouse for about two minutes while it plays by itself, pauses, and closes. That one run proves about five things we can only prove with the real game on your screen.
4. **Try splitting the screen sooner, in play.** (About 10 minutes, when Camera's build is ready.)
   A build with a switch: play with the split as it is, then with it sooner, and say which you want. This is worth doing early, because your answer changes the picture your friends will see.
5. **The store page sitting.** (About 30 minutes, with Tools' checklist open: `docs/tools/store-page-checklist.md`.)
   Create the itch.io account with nothing personal in its name, make the restricted page that only key-holders can see, install its upload tool, and check the settings the list says must stay off. Two approvals are yours alone and are asked for separately: one for the page, one for desktop test builds going to the friends you chose.
6. **A practice upload with Orb 2,** who claims a key on an account of their own. Every upload is your own action; no session uses your sign-in.
7. **Read and listen.** Mark the roughly 150 lines of words a friend will meet, read the note and the guide, and listen to the build for ten minutes with Audio's sheet.
8. **One line saying yes,** asked only when every gate is green. Then the real upload, and the keys sent by your own hand.

One question to add when the package is near: **"The friends' first build has the medium planet only. Big and small come to them as updates. Is that all right?"** I think Orb would say yes; it is Orb's to say.

## 4. The quiet-window schedule

No schedule page exists today, though the path's rule 8 asks for one. "L" is the day GW1c lands.

**Three kinds of time:**
- **Quiet window.** For anything that measures speed. Every session stops its Godot and capture work and starts nothing. The EP announces it ten minutes ahead and Tools' guard confirms nothing is running. A reading counts only if Performance's rule holds before and after (all processors at 60% or under, `docs/perf/audit-2026-10-16.md:54`); otherwise it is void and taken again.
- **Overnight block.** One long run a night, at below-normal priority. Nothing else heavy beside it.
- **Daytime.** Short gates only, three Godot processes a session while a long run is going. A QA batch (six processes, about 25 minutes) never runs beside the EP's gate.

| When | Run | Owner | About | Kind | Who pauses |
| :--- | :--- | :--- | :--- | :--- | :--- |
| L, day | The EP's final gate and the landing | EP | no time on record; allow an hour | Daytime, up to 6 Godot | QA batches wait |
| L, evening | The numbered desktop build; the CI build run and Linux first run | Tools | CI does the long part | Daytime | Nobody |
| L, night | The clash clips re-recorded (they no longer hold a clash), then QA's difficulty batch, one after the other | Tools, then QA | 1.7 h, then 25 min a batch | Overnight | Nothing else heavy |
| L+1, when Orb is at the PC | **Quiet window 1:** Orb's play and one click; straight after, Performance's frame comparison and hitch table on the same build | Orb; Performance | 25 min, then about 45 min | Quiet | Every session |
| L+1 to L+3, days | Camera's window: side-by-sides for the door fixes and the split-sooner build | Camera; Tools' launcher | about 11 min a clip | Daytime, one capture | Nobody |
| L+1 to L+3, nights | The safety method's trial sets | Tools | about 3.9 h a set | Overnight | QA's long stages |
| After Camera's window lands | **Quiet window 2:** Orb tries split-sooner | Orb | 10 min | Quiet enough to play | Captures and batches |
| Big's window | Gate run, big's look, then **quiet window 3** for big's speed reading | EP, Camera, Performance | an hour, then 30 min | Daytime, then quiet | Every session for the reading |
| Candidate night | The full safety set on the candidate; nothing else | Tools; Camera, VFX, Rendering on call | 3.9 h | Overnight | QA; all captures |
| Candidate + 1 night | The reading on the desktop package itself | Tools, Legal's method | not known yet | Overnight | QA; all captures |
| Candidate + 1, when Orb is at the PC | **Quiet window 4:** Orb's click on the candidate; Performance's reading on it | Orb; Performance | 45 min | Quiet | Every session |
| Any time | The two-hour soak; the nightly window readings; the network check | QA, Tools, Netcode | 2 h a platform | CI | Nobody: no time on this PC |
| The friends' evening | Install, two matches, the bench, two files | The friends | 60 to 90 min each | Their Decks | Nobody |

QA's four-hour batches are not on this schedule: nothing in A2 changes the fight's numbers. If a fix does, it takes a night of its own.

## The EP's calls

| Call | My recommendation |
| :--- | :--- |
| Does A2 wait for A1 to close? | No. A1's page says Orb plays the A1 build before A2 starts landing; A2's package work has been landing since Monday, and small may take weeks. Rule that the candidate may be medium only, and put the one question in part 3 to Orb |
| What does X-17 mean for A2? | A2's exit list says X-17 must pass, but none of the gaps tagged X-17 is in A2's own list. My read: a saved check that the computer uses only inputs a player has, on the candidate. Rule it now so it is not found on candidate day |
| Camera's paused safeguards | Un-pause them today. They are the first known fix for job 3 |
| When to ask Orb about the friends and the server | Today. Both pages are small and neither needs a build |
| Rendering's order | The three picture faults before small's fixes: the first is on the friends' path, the second on A1's |
| Accessibility rows that wait for the friends (RL-356) | **Agreed, EP, 2026-12-02:** C13 (flurry tapping), H7 (beam warning) and U4 wait for the friends' package, each stated in plain words before play (Legal's lines on the tester sheet, 1fc02300 and 022439dd); signed by Accessibility (0e1dd995). C8 and V5 must land first |
| X-17 | **A2** (2026-12-02): Encounter's check that the computer uses only player inputs (x17-ai-inputs and Tools' reason row) is in the combined gate s472 |

## Risks

| Risk | What it costs | The guard |
| :--- | :--- | :--- |
| The safety readings do not pass on the round planet | The friends' date moves | Start the method today; Camera's window first; no candidate until it passes |
| A picture change lands after the reading that counts | The night's reading is taken again | Job 2 and Orb's split answer before job 3's reading |
| Orb's sittings and the friends' evenings | A week or two that tokens cannot buy | Steps 1 and 2 go to Orb today |
| Camera is asked for four things at once | Everything behind Camera slips | The order under "Orders that are easy to miss" |
| A gate is red on the day because its page was stale | A day | Job 12 |
| The first-run click has never been run in a real window | Orb's sitting gives a broken record | UI confirms the keys on the first click; a step that fails is a line in the report and the numbers are still saved |

## How this was done

Three Opus readers (A1's open rows; the A2 package and Legal's gates; the long runs and the camera parks), about 0.45M tokens, with no second readers. My own checks: Orb's words in the vision page; the missing caller for the "different version" sentence; the missing store folder, testers' file and channel check; the version file; the first-run sizes file; the split number; Camera's missing record folder. Not read: the CI results on GitHub, most run records, and QA's sample-size page. Durations marked "about" come from the nearest record, not from a run of the same thing.
