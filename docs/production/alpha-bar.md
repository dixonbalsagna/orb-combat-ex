# The alpha bar, re-based (21 December 2026)

Production Operations, for the Executive Producer. This takes sections 1 to 3 of the stand-in's page (docs/ep/proposals/alpha-as-orb-means-it-now-2026-12-21.md) into the register and tracker. The marks are the stand-in's reading of Orb's words, not Orb's ruling; Orb's words are quoted on that page. No date is quoted anywhere here.

**Marks:** kept, changed, dropped, closed; **waiting on Orb (1, 2 or 3)** = one of the three questions on Orb's "are we on track" page (1: what alpha means; 2: the Steam Deck; 3: writing and spoken lines); **open** = nobody has asked Orb, and it is none of the three.

**States:** **met** only with a commit or run that shows the whole line as it now reads. **unproven** = (with the cheapest proof, on the kept lines) no record found, or the record is older than the line, covers part of it, or is for a part that is switched off. Nobody but the owning director has confirmed any row yet.

**The 18 kept lines, re-counted at HEAD (21 December, evening):** 1 met (X-27), 10 not met (X-02, 03, 04, 07, 15, 23, 30, 32, 33, 34), 6 unproven (X-06, 14, 20, 28, 29, 35), 1 left open for QA's run tonight (X-25). Of the other lines, none is met.

**not met** = the latest evidence shows the line failing or a part of it missing. CI evidence is from the last fully green run, on 544b89802; later runs on main failed or had not finished.

**Switches:** 51 rows are on in Orb's copy and off in main (21 December, docs/tools/orb-state-to-main.md: 25 with a written condition, 7 waiting only on another switch, 19 with none). So no line shown only in Orb's copy is shown on main. **The rule (EP, 21 December):** when a copy built from Orb's state has been played by Orb and Orb is happy with it, all its rows go on in main in one landing and the rows are deleted. The usual gates still hold for each row. The count is tracked on next-copy.md.

## 1. The definition

| Line | Mark | What shows it today |
| :--- | :--- | :--- |
| Orb and Orb 2 play | kept | Orb's LAN playtest, docs/ep/reviews/orb-lan-playtest-2026-12-20.md |
| Two named friends, with copies for Windows, Mac and Linux as needed | changed | unproven: no copy has been sent to either; the friend copy's contents are on main (78a50b228) |
| The Steam Deck | waiting on Orb (2) | never run on one |
| Two fighters, full movesets and transformations | kept | unproven as a whole (see X-03, X-04) |
| Each player picks and saves an aura | changed | on main (a37b0e39f), in Orb's copy 790c2477 |
| Forms change the body | changed | unproven: not in Orb's copy |
| Four fighters | waiting on Orb (1); the stand-in marks it open | two are in the game |
| Solo against the computer at every difficulty | kept | unproven (see X-06) |
| Two players on one PC | kept | unproven on the current build |
| LAN 1v1 | kept | unproven (see X-08) |
| LAN 2v2 and couch 2v2 | waiting on Orb (1) | not built for couch; LAN team form only |
| Co-op is Pile-On: tougher enemies, host's waves, juggles, slams, charge-ups, beams, own screen over a network | changed | in Orb's copy 790c2477, switched off on main; smoke run good to play (641c20057). Charge-ups and beams were not fired by the smoke bot |
| Planet from the game's generator with the host choosing details | changed | unproven: same planet on both ends and on every platform not checked |
| Campaign slice | dropped | no campaign at alpha |
| Flight on the wrapped globe; D-pad Up swings or locks the ring | kept | flight is on main; D-pad Up is not built |
| Stances and the director's exchanges; right stick for attacks only; no Escape button | kept | Escape retired (a37b0e39f) |
| A beam is escaped by moving off its line | changed | dropped as a tactic (ADR 0014); struggles are head-on. Re-cut designed, not built (418dc2825) |
| Signatures on RT inputs | changed | the right-stick beam held to its top (7b04bd709, 5d048bdfa) |
| Launches: a hit in the air always flies by the blow; a hard-hit fighter is a projectile | kept and grown | in Orb's copy for Pile-On enemies; through or off buildings is built, off (bb8f21a64) |
| Gravity well | open | Orb's state has a "well" switch; not checked against the line |
| Terrain, buildings and bystanders damaged; buildings stop you and break by force | kept and grown | collapse and see-through in Orb's copy (9b7183f7f); walls built, off (b7049e901, 544b89802) |
| Energy, stamina, health; no health bars | kept | unproven (see X-15) |
| Hero and villain meters, biome signature variants in fights | dropped | ADR 0014; row A-ENERGY-05 |
| A newcomer does seven steps alone on Mac, Linux or Windows | changed | unproven |
| Holds up: frame rate, soak, LAN in step, replays, two homes online | kept, plus online | unproven (see X-23, X-25, X-27, N-1) |
| Desktop download for Windows, Linux and macOS; no browser version | changed | browser online code retired (3daef2330); today's picture is the low setting (ADR 0016) |
| Online hosted play as well as LAN | changed | code on main (a37b0e39f); never played between two homes |
| Restricted itch.io page and Discord reports | open | unanswered |
| Feature freeze after alpha | kept | not reached |

## 2. The exit lines

| Line | Mark | What it asks now | State | Evidence, or why unproven | Confirms |
| :--- | :--- | :--- | :--- | :--- | :--- |
| X-01 | waiting on Orb (2) | Two friends return signed checklists (the two named friends, not Deck owners) | unproven | no copy sent | QA, Tools |
| X-02 | kept | Every gate green on the commit | not met | one gate red, the rest waiting on a named build or on Orb (docs/legal/friend-copy-what-is-left.md, 9fcaf9156) | Legal, Tools |
| X-03 | kept | No dead move cell at the alpha's bar | not met | last reading, 9 November build: empty and repeated cells (docs/controls/coverage-probe.md); probe parked (ff078f12). Controls has it | Controls, Combat |
| X-04 | kept, grown | Each form reached; the body changes | not met | the body change is on in no copy and no landed commit was found. Animation has it; then one scripted match to each form | Animation, Combat |
| X-05 | changed | The modes Orb confirms (answer 1), on three platforms, plus online, pass the smoke suite | unproven | Linux smoke 13 of 13 on the older mode list (b5fe58955); no macOS or online run | QA |
| X-06 | kept | Win-rate bands at each difficulty | unproven | last read on older builds, some bands failed. Cheapest: one scripted batch at the three levels on the next copy's commit | QA |
| X-07 | kept | Unplugged pad pauses; two-pad checklist signed | not met | the pause on unplug passes (CI run 50926679853 on 544b89802); the two-pad checklist is unsigned (f9cf79115). Orb and Orb 2 have it: 15 minutes | Controls, Orb |
| X-08 | changed | LAN 1v1 on two PCs, five matches; add an online row; 2v2 waits (answer 1) | unproven | no five-match record | Netcode |
| X-09 | waiting on Orb (1) | Supported line-ups, couch 2v2 included | unproven | couch 2v2 not built | Modes |
| X-10 | changed | Pile-On: host's waves, tougher enemies, every air hit launches, juggle and slam, charge-ups, beams | unproven | in Orb's copy, headless smoke only (641c20057); no frame record at the largest wave on Orb's PC | Encounter, QA, Performance |
| X-11 | changed | Same seed and choices give the same planet on every platform and both ends | unproven | no cross-platform match on record | World, Netcode |
| X-12 | closed | No campaign | closed | Orb's "GO", 13 November (docs/ep/alpha/audit-2026-11-13/08-orb-answers.md) | EP |
| X-13 | changed | Pillars in one match: drop the step-off beam and the RT signatures; add a body through or off a building and the stick-held signature | unproven | older checklist reading (471d1d4d) | QA |
| X-14 | kept | Crater and trench grow with tier | unproven | no record. Cheapest: a headless script that reads crater width and trench length at base and top form | World |
| X-15 | kept | Energy, stamina and body numbers are data per fighter | not met | the model page exists (docs/design/energy-stamina-body.md); only part of the loop is built (data/fight/vitals.json), row A-ENERGY-01 | Game Design, Combat, Simulation |
| X-16 | dropped | (tested a side-step) | dropped | ADR 0014. A struggle test, if wanted, waits on Orb's pick on the clash toy | QA |
| X-17 | changed | Beams fire only from the right stick | unproven | RT + B retired (7b04bd709); no count on this build | Controls, AI |
| X-18, X-19 | waiting on Orb (2); rewrite for the friends' machines | Install and first match from the guide alone | unproven | no friend has had a copy | UI, QA |
| X-20 | kept | Settings survive a restart | unproven | the two-run restart check passes on Linux (CI run 50926679853 on 544b89802); no Windows run since 6 December. Cheapest: dispatch desktop builds on the commit | UI, Tools |
| X-21 | open | One press saves a report; how it reaches us is unanswered | unproven | report zip on main (A-TOOLS-05); not tried on a friend's machine | Tools |
| X-22 | waiting on Orb (2) | No clipped text on the small screen | unproven | no sweep on the current build | UI |
| X-23 | kept | 60 frames a second on Orb's PC | not met | Orb saw frame drops on camera turns in cities (19 December); cause read (b69a27484), no fix. Performance has it | Performance, Rendering |
| X-24 | waiting on Orb (2) | Frame figure on the friends' real machines; the Deck figure waits | unproven | no machine read | Performance |
| X-25 | kept | Two-hour soaks, memory growth under 10% | open: QA tonight | waits on QA's soak of the next copy. Last pass was on an older build (68d5b9f39) | QA |
| X-26 | kept, felt by Orb | Loading under 15 s; no planet sits at "getting ready" | unproven | stepped build on main (c9c32c7d3), after Orb's copy; no timing on Orb's PC since | Performance |
| X-27 | kept | A replay from another build is refused | met | another build's replay, or one with no build id, is refused with a plain message (CI run 50926679853 on 544b89802, parity and HUD checks; sim/core/replay.gd). Not tried between two real copies | Netcode |
| X-28 | kept | A forced crash leaves a file | unproven | passed on 6 December (desktop builds run 47639186719) and earlier (dc6079b3). Cheapest: run 1 for Linux, run 3 for Windows | Tools |
| X-29 | kept, grown | One command and CI make the builds, macOS included | unproven | Windows and Linux built in run 47639186719 (6 December), a macOS export in the Mac check of 20 December (f87c38216); none on HEAD. Cheapest: dispatch both on the next copy's commit | Tools |
| X-30 | kept | Upload, key, update and roll-back rehearsed | not met | roll-back files written (b154aea2), no rehearsal on record. Tools has it | Tools |
| X-31 | open | The build reaches the friends and can be updated and rolled back | unproven | how it is sent is unanswered | Tools |
| X-32 | kept | Legal's sign-off row for each paper a tester meets | not met | testers' words still draft and waiting on Orb (9fcaf9156). Legal and Orb have it | Legal, Orb |
| X-33 | kept | Change rule, one backlog, clean tree | not met | the rule is in; the backlog is still a draft and the working tree holds hundreds of uncommitted entries. The EP has it | EP |
| X-34 | kept | Shot list renders each milestone | not met | one archive entry (86d59e1a), none since. Marketing has it | Marketing |
| X-35 | kept | No open top-severity bug | unproven | the bug list's count of Orb's problems dates from 14 November and was not re-read. Cheapest: QA re-reads the open top two severities | QA |

## 3. New lines (proposed by the stand-in; none accepted yet)

| # | Line | State | Evidence | Confirms |
| :--- | :--- | :--- | :--- | :--- |
| N-1 | Two homes play a full Pile-On run and a duel online, any pairing of Windows, Mac and Linux | unproven | code on main (a37b0e39f), never run | Netcode, QA |
| N-2 | A saved aura is on the fighter and the other player sees it | unproven | built (a37b0e39f); no two-PC check on record | UI, Netcode |
| N-3 | A standing building stops a fighter; no invisible wall | unproven | built, off (b7049e901, 544b89802) | World, Encounter |
| N-4 | A hard-hit body goes through, bounces or lands by force | unproven | built, off (bb8f21a64, 446c403a7) | Simulation, World |
| N-5 | Each screen shows only its own player; the partner's big moments in the inset | unproven | own screen in Orb's copy; inset built, off (a37b0e39f) | UI, Camera |
| N-6 | The player is never surprised by who their fighter attacks | unproven | target clicks on main (a37b0e39f) | Controls |
| N-7 | No untenable camera move in a crowd fight | unproven | no record | Camera |
| N-8 | Craters, slides and rubble last the match; no quivering ground | unproven | crater check passes (5e86c6b36); rubble after a world swing is a known fault | Rendering |
| N-9 | The low setting plays the same match as the richer one | unproven | no richer setting yet | Rendering |
| N-10 | Every word a friend meets is plain "what you press and see" | waiting on Orb (3) | | UI, Narrative |

## Proving the unproven lines: the runs

All on one commit: the one after the crash-through lands, **once CI on it is fully green** (without that, none of these should start). A run proves a line only if it passes; a fail turns the line to "not met".

| Run | Owner | What it is | Lines it can settle | Cost to Orb |
| :--- | :--- | :--- | :--- | :--- |
| 1 | Tools | One dispatch of the desktop builds | X-20, X-29 (Windows, Linux and the macOS export), X-28 (Linux half) | none |
| 2 | Tools | One dispatch of the Mac check and of the mode smoke | X-05 (the modes on Linux; online and macOS stay open), X-11 (part: matches agree across processors) | none |
| 3 | Tools | The forced-crash check of the Windows build, by hand | X-28 (Windows half) | a few minutes of the PC |
| 4 | QA | One scripted batch at the three levels, with the match checklist and the beam-source count; then a re-read of the bug list | X-06, X-13, X-17, X-35 | none |
| 5 | World | Headless scripts: crater and trench by form; the planet's fingerprint from the same seed and choices on Windows and Linux | X-14, X-11 (the rest) | none |
| 6 | Performance | One quiet reading on Orb's PC: camera turns in a city, the largest Pile-On wave, loading a Big planet | X-23 (now not met), X-26, X-10 (frame half) | the PC left quiet |
| 7 | Netcode, with Orb and Orb 2 | One sitting: two controllers on one PC, then five LAN matches and a full Pile-On run on two PCs; save a replay and open it in the other copy | X-07 (now not met), X-08, X-10 (run length), X-27 (real copies), N-2, N-5, N-6, N-7, N-8, the rubble check | one sitting |
| tonight | QA | The soak (and a rehearsal of the next copy) | X-25 | none |

**No run settles these yet:**
- N-3 and N-4 wait for the crash-through to be switched on, then a QA pass.
- N-1 and the two-home half of X-08 need a friend with a copy and the online build.
- X-01, X-18, X-19, X-21, X-22, X-24 and X-31 wait on a sent copy or on Orb's answers. N-9 waits for a richer setting; N-10 on answer 3.
- X-02, 03, 04, 15, 30, 32, 33 and 34 are not met for want of work, not of a run.

**Run 1 goes first**, as soon as CI is green. Runs 1 to 5 need nothing from Orb and can be called together. Run 6 needs a quiet PC, so it goes on its own.

## What changed on the register

Notes are added to the rows these lines touch (milestone-rows.md, Evidence column): the beam and signature rows, the gravity well, the computer's beams, the bouncing-body row, the planet set-up row, the browser and Deck rows, the two-on-two rows and the download-page row. No row was deleted and no status moved by the note. No whole register row is dropped: the rows touching dropped lines still hold other work. A row's director confirms its note.
