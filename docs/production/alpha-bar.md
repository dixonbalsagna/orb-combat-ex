# The alpha bar, re-based (21 December 2026)

Production Operations, for the Executive Producer. This takes sections 1 to 3 of the stand-in's page (docs/ep/proposals/alpha-as-orb-means-it-now-2026-12-21.md) into the register and tracker. The marks are the stand-in's reading of Orb's words, not Orb's ruling; Orb's words are quoted on that page. No date is quoted anywhere here.

**Marks:** kept, changed, dropped, closed; **waiting on Orb (1, 2 or 3)** = one of the three questions on Orb's "are we on track" page (1: what alpha means; 2: the Steam Deck; 3: writing and spoken lines); **open** = nobody has asked Orb, and it is none of the three.

**States:** **met** only with a commit or run that shows the whole line as it now reads. **unproven** = no record found, or the record is older than the line, covers part of it, or is for a part that is switched off. Nobody but the owning director has confirmed any row yet.

Today no exit line that still stands is met as it now reads.

## 1. The definition

| Line | Mark | What shows it today |
| :--- | :--- | :--- |
| Orb and Orb 2 play | kept | Orb's LAN playtest, docs/ep/reviews/orb-lan-playtest-2026-12-20.md |
| Two named friends (one with a Mac and a Windows PC, one on Linux) | changed | unproven: no copy has been sent to either; the friend copy's contents are on main (78a50b228) |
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
| X-02 | kept | Every gate green on the commit | unproven | the last count had 1 red and 16 waiting (13 December, docs/legal/outside-tester-gates.md) | Legal |
| X-03 | kept | No dead move cell at the alpha's bar | unproven | coverage probe parked (ff078f12) | Controls |
| X-04 | kept, grown | Each form reached; the body changes | unproven | no record | Combat, Animation |
| X-05 | changed | The modes Orb confirms (answer 1), on three platforms, plus online, pass the smoke suite | unproven | Linux smoke 13 of 13 on the older mode list (b5fe58955); no macOS or online run | QA |
| X-06 | kept | Win-rate bands at each difficulty | unproven | read on an older build (471d1d4d), bands not all met | QA |
| X-07 | kept | Unplugged pad pauses; two-pad checklist signed | unproven | pause landed (d0e48be5); checklist written (f9cf79115), not signed | Controls |
| X-08 | changed | LAN 1v1 on two PCs, five matches; add an online row; 2v2 waits (answer 1) | unproven | no five-match record | Netcode |
| X-09 | waiting on Orb (1) | Supported line-ups, couch 2v2 included | unproven | couch 2v2 not built | Modes |
| X-10 | changed | Pile-On: host's waves, tougher enemies, every air hit launches, juggle and slam, charge-ups, beams | unproven | in Orb's copy, headless smoke only (641c20057); no frame record at the largest wave on Orb's PC | Encounter, QA, Performance |
| X-11 | changed | Same seed and choices give the same planet on every platform and both ends | unproven | no cross-platform match on record | World, Netcode |
| X-12 | closed | No campaign | closed | Orb's "GO", 13 November (docs/ep/alpha/audit-2026-11-13/08-orb-answers.md) | EP |
| X-13 | changed | Pillars in one match: drop the step-off beam and the RT signatures; add a body through or off a building and the stick-held signature | unproven | older checklist reading (471d1d4d) | QA |
| X-14 | kept | Crater and trench grow with tier | unproven | no record | World |
| X-15 | kept | Energy, stamina and body numbers are data per fighter | unproven | no page stating the model found | Game Design, Combat |
| X-16 | dropped | (tested a side-step) | dropped | ADR 0014. A struggle test, if wanted, waits on Orb's pick on the clash toy | QA |
| X-17 | changed | Beams fire only from the right stick | unproven | RT + B retired (7b04bd709); no count on this build | Controls, AI |
| X-18, X-19 | waiting on Orb (2); rewrite for the friends' machines | Install and first match from the guide alone | unproven | no friend has had a copy | UI, QA |
| X-20 | kept | Settings survive a restart | unproven | restart check in CI; no real restart on Linux or Mac | UI |
| X-21 | open | One press saves a report; how it reaches us is unanswered | unproven | report zip on main (A-TOOLS-05); not tried on a friend's machine | Tools |
| X-22 | waiting on Orb (2) | No clipped text on the small screen | unproven | no sweep on the current build | UI |
| X-23 | kept | 60 frames a second on Orb's PC | unproven | camera-turn drops in cities are open (b69a27484 reads the cause) | Performance |
| X-24 | waiting on Orb (2) | Frame figure on the friends' real machines; the Deck figure waits | unproven | no machine read | Performance |
| X-25 | kept | Two-hour soaks, memory growth under 10% | unproven | passed on an older build (68d5b9f39) | QA |
| X-26 | kept, felt by Orb | Loading under 15 s; no planet sits at "getting ready" | unproven | stepped build on main (c9c32c7d3), after Orb's copy; no timing on Orb's PC since | Performance |
| X-27 | kept | A replay from another build is refused | unproven | reading only (471d1d4d) | Netcode |
| X-28 | kept | A forced crash leaves a file | unproven | check 7/7 on Windows and Linux on an older build (dc6079b3); nothing on macOS | Tools |
| X-29 | kept, grown | One command and CI make the builds, macOS included | unproven | Windows and Linux shown (CI run 43589936940, older build); no macOS build record | Tools |
| X-30 | kept | Upload, key, update and roll-back rehearsed | unproven | files written (b154aea2), no rehearsal | Tools |
| X-31 | open | The build reaches the friends and can be updated and rolled back | unproven | how it is sent is unanswered | Tools |
| X-32 | kept | Legal's sign-off row for each paper a tester meets | unproven | not counted on the current build | Legal |
| X-33 | kept | Change rule, one backlog, clean tree | unproven | rule replaced 21 December (change-control.md); backlog still a draft; tree not clean | EP |
| X-34 | kept | Shot list renders each milestone | unproven | shot list and first entry (86d59e1a); nothing since | Marketing |
| X-35 | kept | No open top-severity bug | unproven | bug list not re-read on this build | QA |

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

## What changed on the register

Notes are added to the rows these lines touch (milestone-rows.md, Evidence column): the beam and signature rows, the gravity well, the computer's beams, the bouncing-body row, the planet set-up row, the browser and Deck rows, the two-on-two rows and the download-page row. No row was deleted and no status moved by the note. No whole register row is dropped: the rows touching dropped lines still hold other work. A row's director confirms its note.
