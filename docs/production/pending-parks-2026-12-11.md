# Every parked folder against main, 11 December 2026 (main e3e70894)

Production Operations, for the EP (not for Orb). Reading only: nothing was moved or deleted, and no Godot was run. **584 entries** (a folder, or a loose file) under docs/*/pending, 22 owner folders. Nothing is decided here; the EP clears the folders.

## How each state was found

- **Patches** (390 entries hold one or more .patch or .diff): each was tried against main with git apply, backwards and forwards, and its added lines were counted on main. "Landed" means the patch reverses cleanly, so its change is on main exactly; the commit shown is the oldest one that added a distinctive line of it. "Landed, edited since" means 80 percent or more of its added lines are on main now; the commit is the one that first added a line from it (blank where the search found none).
- **Apply scripts** (apply-*.cjs in docs/tools/pending) were run on a scratch copy of main, never in the repo. Four change nothing on a re-run; the rest change or break newer files (one removes 52 lines from a schema), so they are history, not work to land.
- **Notes, data and records** with no patch: each file was matched byte for byte against a file on main outside the pending folders.
- This is mechanical. A park can be partly landed under another name, and a stale patch can still carry a good idea. "Not on main" does not mean "wanted".
- "README names Orb" in the notes means the park's own pages mention an answer or a look of Orb's still owed; it was found by text search, not by asking the owner.

## Count

| State | Entries |
| :--- | ---: |
| Landed: the patch reverse-applies to main (proved) | 77 |
| Landed, edited since: the patch's added lines are on main (80 percent or more), the files were changed again afterwards | 198 |
| Live: the patch applies to main today, so it can still be landed | 24 |
| Partly on main: 50 to 80 percent of the added lines are there | 45 |
| Not on main and no longer applies, and its own page says closed, dropped, withdrawn, rejected or superseded | 15 |
| Not on main and no longer applies, and nothing says it was closed (needs a re-cut or the EP's retire) | 67 |
| Historic apply scripts: a re-run on main changes or breaks newer files, so none may be run | 67 |
| Notes, data and records with no patch: no copy of the files on main (read, not landed; nothing to apply) | 91 |


## Live: the patch applies to main today, so it can still be landed (24)

**architecture** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| boxkey-gw1c/ | 2 |  | Parked: SimField's box keys can't alias at any planet size (owed before colossal is offered) |

**art** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| desert-tone-on-tone/ | 4 |  | Park: the desert's tone-on-tone palette (Art, 2026-10-27) |

**combat** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| rival-finisher-words/ | 3 |  | rival-finisher-words: the Rival's finisher, re-cut to today's rules (not committed) |
| split-refine/ | 8 |  | The nine cells: a refinement, stacked on the split (not committed) |

**controls** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| coverage-probe/ | 2 |  | coverage-probe (park, on HEAD 51b840f5; re-parked 2026-11-14 with Combat's cells, and again wit |

**director** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| base-ender/ | 2 |  | Parked: the row "a base string's ender launches" (it passes on main), and the finding behind it |
| beam-standoff-planet/ | 2 |  | Parked: the beam's stand-off shove works on the planet (a real fault GW1b uncovered) |
| mood-r1-r2a/ | 3 |  | Parked: the mood window, R1 and R2a (re-cut on Game Design's calls of 2026-12-06) (not committed) |

**rendering** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| crater-floor-control/ | 2 |  | The crater floor's tone off: a scratch switch for VFX's flash control (never lands) |
| heat-glow-control/ | 2 |  | The ground's heat glow off: a scratch switch for VFX's next flash control (never lands) |
| relief-snow/ | 2 |  | Park (GW1c): the snow and the rock line by the size's relief (Rendering, 2026-11-22) |

**tools** (7)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| act-clock-cases/ | 2 |  | act-clock-cases: self-test cases for `actClock` in mood.json (not committed) |
| arc-size-cases/ | 2 |  | Review of Encounter's schema grant for `arcBySize`, with its cases (GW1c; Tools, 2026-11-14) |
| black-box-planet/ | 2 |  | The black box playback starts a match on a planet the page has not loaded (Tools, parked 2026-1 |
| brink-act-cases/ | 2 |  | brink-act-cases: self-test cases for `actBeats.toTop` in mood.json (not committed) |
| capture-owner/ | 2 |  | capture-owner: a capture without a session name is refused (not committed) |
| lake-places-cases/ | 2 |  | Review of World's lakeMax and lakeSpill schema lines and its six world-checks lines, with cases |
| mood-chains-cases/ | 2 |  | mood-chains-cases: the schema grant for `chains` is accepted, with five cases (not committed; closed) |

**vfx** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| hash-check-strip/ | 2 |  | Park: hash-check-strip (VFX, 2026-11-14): must land AFTER Rendering's globe-default |
| power-burn/ | 2 |  | The burn and the trail read launch speed (VFX's half of the power scale, 2026-11-01): built, ch (not committed; dropped) |
| scar-thin/ | 2 |  | scar-thin (VFX, 2026-11-29): the beam scar, narrower (README names Orb; not committed) |

**world** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| crater-tiers/ | 3 |  | Park: A-WORLD-06, crater width by tier, with its ratio check (World, 2026-11-14; EP order, Game |
| forest-fire-linger/ | 3 |  | Fires that linger: alternate numbers for forest fire (parked, data and a measuring tool) |
| meteor-power/ | 2 |  | meteor-power: the meteor keeps its bowl under the power model (World, 2026-11-02) |

## Partly on main: 50 to 80 percent of the added lines are there (45)

**architecture** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| intro-store/ | 3 |  | Parked: a played intro and a skipped one start the same match on a planet (GW1b, before the fli (dropped) |

**audio** (5)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| biomes-fine/ | 10 |  | Park: the fine biomes (Audio and Music, rebased on HEAD 2026-10-26) (rejected/retired/closed) |
| warm-async/ | 22 |  | Park: the audio warm-up across frames (Audio and Music, 2026-10-26) (dropped) |
| warm-async-2/ | 10 |  | Park: the audio warm-up across frames, re-cut (Audio and Music, 2026-10-26) (dropped) |
| warm-async-3/ | 8 |  | Park: the audio warm-up, the common hits first (Audio and Music, 2026-10-27) (dropped) |
| water-v2/ | 9 |  | Park: water v2 sounds (Audio and Music, 2026-10-26) (closed) |

**camera** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| gw1a-pins/ | 2 |  | Parked: Camera's checks under GW1a's whole data (gw1a-pins) |
| travel-point/ | 2 |  | Parked: the travel budget's cut on a beam's rise goes where the rise ends |

**combat** (5)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| cards/ | 6 |  | The Demon Cyborg as the Courier: his moves on one page (README names Orb; closed) |
| energy/ | 10 |  | The Demon Cyborg: energy moveset (parked) (dropped) |
| movegen/ | 15 |  | The launcher, energy in reach, and a plan for vicious (superseded/withdrawn/dropped/closed) |
| rally/ | 10 |  | The Demon Cyborg in a rally: appetite (withdrawn) |
| roster/ | 12 |  | Review sheet: the five stances, both fighters (dropped/closed) |

**controls** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| quick-read/ | 2 |  | Parked: the quick read (responsiveness), the timing keys and their schema (closed) |

**director** (8)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| clash-end/ | 2 |  | Parked: the beam struggle's end as an event, for the shockwave and the crater |
| depth-d1a/ | 3 |  | Depth, slice D1: the director's part, sized |
| grapple-g1/ | 7 |  | The grapple, slice G1: the catch, the clinch and the throws (parked, 2026-10-17) |
| grapple-g2/ | 3 |  | The grapple, slice G2: the tie-break, the time's first move, the AI's throws (parked, 2026-10-1 |
| launch-anywhere/ | 5 |  | Launch anywhere: the launcher from any point in a string (parked, rebuilt 2026-10-17) |
| rally/ | 7 |  | The daze, the sell and the rally (parked 2026-10-25, re-cut 2026-10-26) (README names Orb) |
| town-levers/ | 8 |  | The planner's levers for buildings: staying in town, and aiming for one (retired) |
| w4-checks/ | 2 |  | Parked: three check fixes for the W4 landing (s472b) (not committed) |

**perf** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| orb-one-click/ | 8 |  | A one-click test for Orb's PC (park) (not committed) |

**qa** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| w4-read/ | 3 |  | W4 combined read: rows and script (QA, prepared 2026-12-02, run 2026-12-02 to 03) |

**rendering** (7)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| 2026-10-31-swing-test/ | 22 |  | 2026-10-31: the swing test's sources (Rendering). Not a park to land |
| 2026-10-31b-near-towers/ | 2 |  | Parked: Orb's near-tower pick (`2026-10-31b-near-towers`) (README names Orb) |
| 2026-11-01d-building-band/ | 2 |  | The band between the camera and the fight stays clear |
| 2026-11-01e-crater-line/ | 2 |  | The foreground drops for a fight in a crater |
| 2026-11-01s-tile-level-word/ | 2 |  | A tile's data level kept apart from its layer number |
| cover-on-flatten/ | 6 |  | cover-on-flatten: the tile ground draws the level floor, and what stands on it follows (not committed) |
| crater-look-default/ | 2 |  | Art's crater and scar look on by default: the black fill gone (A-RENDER-04) (README names Orb) |

**tools** (10)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| ci-budgets-gw1b/ | 2 |  | ci-budgets-gw1b (park, Tools, 2026-11-22; the EP's low-priority order) |
| flash-capture-budget.patch | 1 |  |  |
| flash-capture-hold.patch | 1 |  |  |
| flash-capture-mashcity.patch | 1 |  |  |
| flash-capture-skip.patch | 1 |  |  |
| flash-capture-variant.patch | 1 |  |  |
| gw1b-ci-lines/ | 2 |  | gw1b-ci-lines (park, Tools, 2026-11-21; the EP's order, review B-23) |
| phrases-schema/ | 2 |  | phrases-schema (Tools, 2026-11-01): the schema, map row and cases for Combat's phrases |
| preview-stack-v6/ | 10 |  | Park: the preview stack, v6 (Tools, 2026-11-01): Audio's status line on the page (dropped) |
| x17-reason/ | 2 |  | x17-reason: why ai_inputs_check.gd is not a CI line (not committed) |

**vfx** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| clash-wave/ | 3 |  | The beam clash's shockwave at the meeting point (VFX, 2026-11-02): built behind a switch, off; (not committed) |
| energy-language/ | 2 |  | One energy in every beam, blast and impact (VFX, 2026-11-01): parked, private look (not committed) |

**world** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| flood-on/ | 4 |  | Park: flood-on (World, 2026-12-07). Recommendation: do not land it yet (not committed) |
| ground-read-nolift/ | 2 |  | Park: two picture reads that skip the crater floor's lift (World, 2026-12-02; EP's brief from ` (README names Orb; not committed) |

## Not on main and no longer applies, and nothing says it was closed (needs a re-cut or the EP's retire) (67)

**architecture** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| clock-by-body/ | 2 |  | Prototype: the clock by body. Not for landing. (1 target file(s) not on main) |
| length-l4-300/ | 2 |  | Length L4: wear per damage 275 to 300 (Simulation, 2026-12-01) (not committed) |

**camera** (15)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| a2-zoom-in/ | 2 |  | Parked: the panes' zoom-in eases after a split or a slam's join (a2-zoom-in) |
| a3-never-lost/ | 4 |  | Parked: never lost (a3-never-lost) (1 target file(s) not on main) |
| damage-inset/ | 3 |  | director-22: the damage inset (parked, off) (5 target file(s) not on main) |
| director-21-low-launch.patch | 1 |  |  |
| gw1b-camera-checks/ | 2 |  | Parked: the four camera checks red on the GW1b stack (gw1b-camera-checks) |
| gw1b-chase-rebase/ | 2 |  | Parked: chase_rush's top-power step limit re-based to the plain chase's (gw1b-chase-rebase) (README names Orb) |
| gw1b-scape-side/ | 2 |  | Parked: the landscape shot keeps the side it leans to (gw1b-scape-side) |
| launch-hold-reduced/ | 2 |  | Parked: under Reduce flashing, a fast launch flight holds the frame (launch-hold-reduced) (README names Orb) |
| launch-wide/ | 2 |  | Parked: a fast launch pulls wide to the readable size (launch-wide) |
| others-frame/ | 2 |  | Parked, paused: the other fight in the frame (others-frame) (README names Orb; 1 target file(s) not on main) |
| pan-speed/ | 2 |  | Parked: each pane's pan speed, for Rendering (pan-speed) (not committed; 1 target file(s) not on main) |
| reduced-flight-frame/ | 98 |  | reduced-flight-frame: sky-side framing and level follow in fast free flight (options 1 and 2, p (README names Orb; not committed; 2 target file(s) not on main) |
| reduced-floor/ | 2 |  | Parked: under Reduce flashing, a fast pane may go below the readable size (reduced-floor) |
| reduced-no-shake/ | 5 |  | reduced-no-shake: no camera shake under Reduce flashing (park, 2026-11-30, on main 57ff62df) (not committed; 1 target file(s) not on main) |
| reduced-pan-cap-flight/ | 44 |  | reduced-pan-cap-flight: the pan cap for every fast chase, not only a launched body (option 0, p (README names Orb; not committed) |

**combat** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| mixed-string/ | 14 |  | The mixed string, a built prototype (map row 34, Orb's C9) (not committed) |

**controls** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| w12-target-actions/ | 7 |  | Parked: the four target actions (previous, next, partner, call), behind `switches.targetActions (README names Orb; not committed; 3 target file(s) not on main) |

**director** (7)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| arc-by-size/ | 4 |  | Parked: the authored curves on small planets (arcBySize, GW1c) (2 target file(s) not on main) |
| blackbox-clip-fix/ | 2 |  | For Tools: two fixes so a black box playback is the recorded match |
| brunt-tier1/ | 2 |  | Parked: the building preference from tier 1 |
| medium-close/ | 2 |  | Parked: Medium's brinkHunt.close, 0.25 → 0.20 (not committed) |
| power-on/ | 3 |  | Parked: Encounter's part of the energy model on by default (slam-and-pace section 2) (2 target file(s) not on main) |
| town-sea/ | 1 |  |  |
| wall-hold-air/ | 3 |  | Parked: no pull back to the fight line through the air after a wall (with World's held cityHold (README names Orb; 1 target file(s) not on main) |

**rendering** (11)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| 2026-10-30i/ | 2 |  | 2026-10-30i: civilians' feet stay on the ground (Rendering). UNFINISHED: do not land yet (README names Orb; 1 target file(s) not on main) |
| 2026-10-30j/ | 2 |  | 2026-10-30j: the crowd's cycles read the sim's tick (Rendering). UNFINISHED: do not land yet |
| 2026-11-01f-fine-cells/ | 2 |  | 32 units near the fight |
| 2026-11-01w-no-street-on-steep/ | 2 |  | No street paint on a slope |
| calm-ground-on/ | 2 |  | calm-ground-on: the calm-ground trial switched on (README names Orb; not committed) |
| calm-ground-trial/ | 3 |  | calm-ground-trial: calmer ground bands and skyline under Reduce flashing, a switch for Orb to c (README names Orb; not committed) |
| calm-tones/ | 4 |  | The calm tones: facades and mountainsides calmer in the flash register's reduced mode (for the (README names Orb) |
| others-near/ | 2 |  | 2v2: the other fight's bodies with --others, its light only with the effects word, its hub only |
| tile-keys/ | 2 |  | Tile footings kept by the tiles they read |
| water-everywhere/ | 2 |  | Lakes under plans.everywhere: water drawn, at the lake's level (for GW1b) |
| zigzag-diagnosis/ | 2 |  | The zigzags on the small planet: the cause, four fixes, and why none lands yet (not committed) |

**sim** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| act-clock/ | 3 |  | The act clock (Simulation, 2026-12-03) (not committed; 1 target file(s) not on main) |

**tools** (12)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| box-turn-world-line/ | 3 |  | box-turn-world-line: the world-checks line for World's box-turn-world, last in "run" (not committed) |
| charge-lost-row/ | 2 |  | charge-lost-row (Tools park, 2026-11-09) |
| ci-tile-check/ | 2 |  | ci-tile-check (Tools, 2026-11-01): the tile check's CI step, landing WITH the tile ground |
| combat-energy-schema.patch | 1 |  |  (2 target file(s) not on main) |
| far-streets-line/ | 2 |  | far-streets-line: the world-checks line for World's far-streets, last in "run" (not committed) |
| handover-row/ | 2 |  | handover-row (Tools park, 2026-11-09) |
| hitstop-row/ | 2 |  | hitstop-row (Tools park, 2026-11-09) |
| lakefirst-line/ | 3 |  | lakefirst-line: the world-checks line for World's lake_first_build_check (not committed) |
| lan-kit-ci-line/ | 2 |  | lan-kit-ci-line: CI runs Netcode's LAN-folder words self-test (not committed) |
| mms-tweaks/ | 2 |  | mms-tweaks (Tools, 2026-11-10): SCRATCH ONLY, never for main |
| rail-row/ | 2 |  | rail-row (Tools park, 2026-11-09) |
| subsoil-faces-schema.patch | 1 |  |  |

**ui** (7)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| beam-alert-split/ | 4 |  | beam-alert-split (UI & UX, 2026-12-02; H7 option A): the beam alert in split screen (not committed; 5 target file(s) not on main) |
| c8-latched-charge/ | 2 |  | c8-latched-charge, re-cut by UI as owner (2026-12-02) (not committed; 5 target file(s) not on main) |
| lan-cards/ | 4 |  | lan-cards (UI & UX, 2026-12-03): the Play over a network screens, built (not committed; 16 target file(s) not on main) |
| lan-cards-words/ | 4 |  | lan-cards-words (UI & UX, 2026-12-03): Accessibility's two wording fixes on the network cards (not committed; 7 target file(s) not on main) |
| privacy-words/ | 4 |  | privacy-words (UI & UX, 2026-12-02; A-LEGAL-12; Legal RL-342, RL-346): one set of privacy words (not committed; 7 target file(s) not on main) |
| sound-line/ | 5 |  | The start menu's sound line (parked, not committed; lands only if Orb's next play shows a pad d (9 target file(s) not on main) |
| split-row/ | 5 |  | split-row (UI & UX, 2026-12-02; Simulation's A-CODE-01): the Split screen row on main (not committed; 5 target file(s) not on main) |

**vfx** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| aura-medium/ | 2 |  | aura-medium: no shake in the aura at Medium (L13) (not committed) |
| biome-fx/ | 2 |  | Parked: biome effects, window 1 (impacts and landings in Art's plume language) |
| warm-first-use/ | 2 |  | Parked: warm every first draw in the real pane (VFX, 2026-10-22) (1 target file(s) not on main) |

**world** (7)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| civilians-removed/ | 2 |  | civilians-removed: QA's switch (World, 2026-11-02) (1 target file(s) not on main) |
| crater-collapse/ | 2 |  | crater-collapse: a big bowl brings down what stands in it (World, 2026-11-01) (1 target file(s) not on main) |
| everywhere-knock/ | 2 |  | Park: "a knock in reach of a building aims at it", and why Encounter's staged one didn't (World |
| ground-check-w4/ | 2 |  | Park: ground_check's pinned hashes after window 4 (World, 2026-12-02; EP's brief) (not committed) |
| places-reached/ | 2 |  | places-reached: the places the fight reached, and their people (World, 2026-11-02) (1 target file(s) not on main) |
| ring-town/ | 3 |  | Ring through the opening's nearest town: a record, **don't apply** (World, 2026-12-07) (not committed; 1 target file(s) not on main) |
| wall-hold-on/ | 3 |  | Park: the wall that holds him, switched on (World, 2026-11-14; A1 brief item 4, A-WORLD-10) |

## Not on main and no longer applies, and its own page says closed, dropped, withdrawn, rejected or superseded (15)

**accessibility** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| c8-latched-charge/ | 2 |  | Park: C8, Latched charge and Charges off are listed (Accessibility, 2026-12-02) (not committed; superseded) |

**camera** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| anchor-whip/ | 40 |  | anchor-whip: two camera whips the travel budget hid, and the drawn zoom's cap (park, re-cut 202 (not committed; dropped) |
| door-judder/ | 5 |  | door-judder: two camera bugs in a pane following a rush, parked OFF (2026-12-01, on main f35baa (not committed; dropped) |
| reduced-pace/ | 2 |  | Parked: the camera's slower pace under Reduce flashing (reduced-pace) (closed) |

**director** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| plan-cost/ | 7 |  | PROP SMASH's plan cost (Encounter, 2026-10-30): WITHDRAWN, 2026-10-31 (withdrawn) |
| swing-warm/ | 2 |  | Parked: the place table, read a few places a tick from the fight's start (withdrawn) |

**rendering** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| calm-windows-trial/ | 3 |  | calm-windows-trial: calmer window grids and pale towers under Reduce flashing, a switch for Orb (README names Orb; not committed; rejected) |

**tools** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| mixed-schema/ | 2 |  | mixed-schema (Tools, 2026-11-01): the schema, map row and cases for Combat's mixed string (closed) |

**ui** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| restart-program/ | 5 |  | restart-program (UI & UX with Tools, 2026-12-01; X-20): settings survive a real restart of the (not committed; 8 target file(s) not on main; closed) |

**vfx** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| aura3d/ | 4 |  | Parked: Orb's 3D auras (VFX, 2026-10-18) (README names Orb; 9 target file(s) not on main; closed) |

**world** (5)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| cancel-keep/ | 2 |  | cancel-keep: a cancel or a new pick keeps the turn's ring jobs for the rollback window (World, (dropped) |
| crater-floor-b/ | 2 |  | Park: the crater floor's shape is a data choice: level (A), follows the slope (B), or B capped (README names Orb; not committed; rejected) |
| memory-under-model/ | 2 |  | Park: a building remembers under the energy model (World, 2026-11-20; the real fault of the che (closed) |
| relief-cap-gw1c/ | 2 |  | Park (GW1c): the relief cap of the small planet sizes (World, 2026-11-20; Art's ruling: 0.3 of (closed) |
| wall-hold-split/ | 3 |  | Park: wall-hold-on, the key split (World, 2026-11-14; EP order: "building memory on, and the ol (closed) |

## Notes, data and records with no patch: no copy of the files on main (read, not landed; nothing to apply) (91)

**animation** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| README.md | 1 |  | Animation's parked patches |

**architecture** (5)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| arena-conditions.md | 1 |  | The shifting arena: Simulation's conditions on World's windows 0 and 1 |
| fighter-split.md | 1 |  | Patch plan: the fighter rename onto neutral ids |
| README.md | 1 |  | Pending core slices (README names Orb) |
| shots-events-and-kinds.md | 1 |  | Patch plan: VFX's shot event asks, and four more shot kinds |
| zip-and-brawl-core-notes.md | 1 |  | Core notes for Encounter's zip slice and brawl B1 |

**audio** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| audio-resume/ | 3 |  | Park: keep the page's audio running (Audio and Music, 2026-11-01, overnight; re-cut after Tools |

**camera** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| build-ready/ | 3 |  |  |
| director-21-low-launch.md | 1 |  | director-21: the launch chase low over open ground (parked) (README names Orb) |
| w9b-camera-pins/ | 0 |  |  |

**combat** (36)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| a-press/ | 7 |  | A: the grab in a brawl, the taunt from afar (not committed) |
| audit-2026-10-30.md | 1 |  | Audit of `docs/combat/pending`, 2026-10-30 (README names Orb) |
| biomes/ | 3 |  |  |
| brawl-endings-and-trades.md | 1 |  | Brawls that end without a launch, and the trade beats |
| brawl-prep.md | 1 |  | Combat's data for the brawl (README names Orb) |
| channel.rival.json | 1 |  |  |
| clashes.antihero.wave5.json | 1 |  |  |
| energy.antihero.wave6.json | 1 |  |  |
| entries.antihero.wave2.json | 1 |  |  |
| golive-step1.md | 1 |  | Go-live step 1: wave 1's long and mid-range strikes in today's game |
| golive-step1.picks.json | 1 |  |  |
| grabs.antihero.wave4.json | 1 |  |  |
| grapple/ | 1 |  |  |
| kit.antihero.wave7.json | 1 |  |  |
| land-right-hand.md | 1 |  | Landing Combat's right-hand parks (not committed) |
| launch-pair.json | 1 |  |  |
| move-table/ | 2 |  | move-table: Combat's notes on the coverage probe's cells (S4) |
| moveset.antihero.m0.json | 1 |  |  |
| pingpong.antihero.wave3.json | 1 |  |  |
| power-shares/ | 2 |  | Shares of energy, for every launching move (not committed) |
| README.md | 1 |  | Combat's parked data (README names Orb) |
| recipes.brawl.json | 1 |  |  |
| repetition/ | 4 |  | What repeats after five minutes (not committed) |
| strikes.antihero.wave1.json | 1 |  |  |
| strikes.launchpair.json | 1 |  |  |
| templates.agency.json | 1 |  |  |
| templates.brawl.json | 1 |  |  |
| throwables/ | 1 |  |  |
| wave1-strikes.md | 1 |  | Wave 1: the Anti-hero's key strikes, as specs to pose from (README names Orb) |
| wave2-entries.md | 1 |  | Wave 2: the Anti-hero's entries, as specs to pose from |
| wave3-pingpong.md | 1 |  | Wave 3: the ping-pong rally, its ender and the flight paths |
| wave4-grabs.md | 1 |  | Wave 4: the grab and throw family, with the turning throw (README names Orb) |
| wave5-clashes.md | 1 |  | Wave 5: the pulse clashes and the three beam answers |
| wave6-energy.md | 1 |  | Wave 6: the energy family |
| wave7-first-kit.md | 1 |  | Wave 7: the first kit |
| waves-index.md | 1 |  | The Anti-hero's moveset: the waves on one page |

**director** (9)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| launch-spike/ | 3 |  | The spike, the pay down, the teched landing a flip, free from the apex (parked, 2026-10-23) |
| nine-cells-pass2/ | 4 |  | The nine cells, pass 2: the charged medium, parked (2026-10-13) |
| one-v-many-s2/ | 6 |  | One versus many, stage 2: the partner and the ring (design, waiting for stage 1) |
| one-v-many-s3/ | 7 |  | One versus many, stage 3: the interjection and the guards' rules, parked (2026-10-15) |
| perfect-guess/ | 4 |  | The AI's perfect block against a charge: a guess, never a reaction (parked, 2026-10-16) |
| recipe-keys/ | 4 |  | Combat's two recipe keys, read by the director (parked, 2026-10-16) |
| return/ | 5 |  | The director's cue names for multi-fighting, the tenth round and the return (agreed list, 2026- |
| run-cue/ | 3 |  | UI's run on the blow cue (parked, 2026-10-16) |
| x06-bands/ | 1 |  | X-06: landed (8006fe3d, 2026-11-23) |

**marketing** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| desktop-capture/ | 1 |  | A clip from the exported desktop program (A-MARKET-03): plan and what blocks it (not committed) |

**narrative** (19)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| beat_templates.json | 1 |  |  |
| campaign_templates.json | 1 |  |  |
| canon_planet_names.json | 1 |  |  |
| energy_names.json | 1 |  |  |
| filler_templates.json | 1 |  |  |
| intro_lines.json | 1 |  |  |
| intro_plots.json | 1 |  |  |
| keepsakes.json | 1 |  |  |
| opponent_grounds.schema.json | 1 |  |  |
| place_names_table.json | 1 |  |  |
| place_names_table2.json | 1 |  |  |
| planet_names.json | 1 |  |  |
| provenance_hw11.json | 1 |  |  |
| provenance_mc.json | 1 |  |  |
| rally_names.json | 1 |  |  |
| run_lines.json | 1 |  |  |
| run_screens.json | 1 |  |  |
| story_beats.json | 1 |  |  |
| titles.json | 1 |  |  |

**qa** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| soak/ | 5 |  | The two-hour soak of the built desktop program (parked; QA, path job 14, 2026-11-25) |

**rendering** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| 2026-10-27k/ | 8 |  | 2026-10-27k: the signature clip's desert, two attempts that do NOT pass (Rendering) |
| 2026-10-27m/ | 4 |  | 2026-10-27m: the terrain's fragment on the Radeon, a probe (Rendering) |
| 2026-10-27n/ | 2 |  | 2026-10-27n: the planet's sky tint, built but not yet run (Rendering) |

**tools** (8)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| b1-tools/ | 1 |  | B1's Tools piece: the header, the refusal and the home (A-NET-05; Tools, parked 2026-11-14) |
| ci-later/ | 1 |  | CI steps held until the thing they run is on main (Tools, 2026-11-14) |
| crash-file/ | 1 |  | Park: the forced-crash check (Tools, 2026-11-23; path to Alpha 1, job 14, X-28), piece 1 of Too |
| infer-schema.cjs | 1 |  |  |
| linux-first-run/ | 1 |  | Park: the Linux numbers half of the first run, in CI (Tools, 2026-11-23; EP ruling and Legal RL |
| match-flash-read/ | 0 |  |  |
| README.md | 1 |  | Pending schema changes |
| xref-movegen.js | 1 |  |  |

**ui** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| README.md | 1 |  | UI parks: keep or drop (UI & UX, 2026-11-30) |

**world** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| field-static-memo/ | 1 |  | Request to Simulation: a static memo in SimField (World, 2026-11-02) |
| gen3-field/ | 1 |  | Park: gen3-field (World, 2026-10-31 to 11-01) |
| globe-step2/ | 2 |  | Park: a hard impact still buries on dented ground, and a refused dig sends crater_refused (Worl |

## Historic apply scripts: a re-run on main changes or breaks newer files, so none may be run (67)

**combat** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| apply-order.md | 1 |  | The launch pair's combat data: readiness and apply order (README names Orb) |

**tools** (66)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| apply-2b.cjs | 1 |  |  |
| apply-anim-agency.cjs | 1 |  |  |
| apply-anim-burst-set.cjs | 1 |  |  |
| apply-anim-flight.cjs | 1 |  |  |
| apply-anim-gestures.cjs | 1 |  |  |
| apply-anim-hold-pose.cjs | 1 |  |  |
| apply-anim-keyset-release.cjs | 1 |  |  |
| apply-anim-riposte.cjs | 1 |  |  |
| apply-anim-strength-hold.cjs | 1 |  |  |
| apply-anim-superheavy.cjs | 1 |  |  |
| apply-anim-zip-under.cjs | 1 |  |  |
| apply-anim-zip2.cjs | 1 |  |  |
| apply-art-sky-colour.cjs | 1 |  |  |
| apply-audio-beat-cues.cjs | 1 |  |  |
| apply-audio-brawl-cues.cjs | 1 |  |  |
| apply-aura-fixtures.cjs | 1 |  |  |
| apply-beamplay.cjs | 1 |  |  |
| apply-biomes-brunt.cjs | 1 |  |  |
| apply-biomes-contact.cjs | 1 |  |  |
| apply-brawl-1c.cjs | 1 |  |  |
| apply-brawl-9d.cjs | 1 |  |  |
| apply-brawl-c1.cjs | 1 |  |  |
| apply-brawl-c2.cjs | 1 |  |  |
| apply-brawl-recipes.cjs | 1 |  |  |
| apply-brawl-required-keys.cjs | 1 |  |  |
| apply-brawl-round2-keys.cjs | 1 |  |  |
| apply-brawl0.cjs | 1 |  |  |
| apply-brawl1.cjs | 1 |  |  |
| apply-combat-depth.cjs | 1 |  |  |
| apply-contact.cjs | 1 |  |  |
| apply-core-medium.cjs | 1 |  |  |
| apply-dummy-pairings.cjs | 1 |  |  |
| apply-fighters-more.cjs | 1 |  |  |
| apply-howto-notes.cjs | 1 |  |  |
| apply-input-c2a.cjs | 1 |  |  |
| apply-intro-default.cjs | 1 |  |  |
| apply-intro2.cjs | 1 |  |  |
| apply-ladder-rates.cjs | 1 |  |  |
| apply-lanes-window.cjs | 1 |  |  |
| apply-laststand.cjs | 1 |  |  |
| apply-launch.cjs | 1 |  |  |
| apply-m1b.cjs | 1 |  |  |
| apply-movegen.cjs | 1 |  |  |
| apply-pairlive.cjs | 1 |  |  |
| apply-parked-schemas.cjs | 1 |  |  |
| apply-pieces.cjs | 1 |  |  |
| apply-protag.cjs | 1 |  |  |
| apply-recipes.cjs | 1 |  |  |
| apply-shared-fighter-files.cjs | 1 |  |  |
| apply-shots.cjs | 1 |  |  |
| apply-slice10.cjs | 1 |  |  |
| apply-slice11.cjs | 1 |  |  |
| apply-slice13.cjs | 1 |  |  |
| apply-slice14.cjs | 1 |  |  |
| apply-slice3.cjs | 1 |  |  |
| apply-slice9.cjs | 1 |  |  |
| apply-split-keys.cjs | 1 |  |  |
| apply-stages.cjs | 1 |  |  |
| apply-targets.cjs | 1 |  |  |
| apply-ui-fighter-names.cjs | 1 |  |  |
| apply-ui-stances.cjs | 1 |  |  |
| apply-uppercut.cjs | 1 |  |  |
| apply-wear-mood.cjs | 1 |  |  |
| apply-wear-shots.cjs | 1 |  |  |
| apply-world-keys.cjs | 1 |  |  |
| apply-zip1.cjs | 1 |  |  |

## Landed, edited since: the patch's added lines are on main (80 percent or more), the files were changed again afterwards (198)

**animation** (12)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| air-brake-looks.patch | 1 | 4890bdd9f |  (not committed) |
| beam-shove.patch | 1 | 3c9005ac4 |  (not committed) |
| brawl-charged-release/ | 3 | 736e43174 | brawl-charged-release (Animation, 2026-12-02): the two fixes from the note, render only (not committed) |
| brawl-enders/ | 3 | e4afb5c70 | brawl-enders (Animation, 2026-12-02): the follow-up to brawl-charged-release, render only (not committed) |
| charge-plant/ | 3 | d54143727 | charge-plant (Animation, 2026-12-02): the grab-charge's planted charge, 4 ticks after the plant (not committed) |
| drive-palm-chamber/ | 2 | 5181c0e2b | drive-palm-chamber (Animation, 2026-12-02): charge only (the EP's pick (b)) (not committed) |
| flight-strikes.patch | 1 | a8bc66e25 |  (not committed) |
| snap-poses/ | 4 | 11be1db94 | snap-poses (Animation, 2026-12-02): the snap on the body, for the gravity well (not committed) |
| spark-y-derive/ | 3 | 59a5cde6e | spark-y-derive (Animation, 2026-12-03): the render reads the spark's height instead of copying (not committed) |
| stick-pre-schema.patch | 1 | 3c9005ac4 |  (not committed) |
| stick-pre.patch | 1 | 3c9005ac4 |  (not committed) |
| water-tile-check/ | 9 | 0f33d9442 | Water on the globe ground: a check, re-parked with the finer tiles (Animation, 2026-11-20); re- |

**architecture** (8)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| beamseg-trial/ | 2 | b571893cb | The beam stream joins the beam trial (Simulation, 2026-12-01; re-cut 2026-12-02) (not committed) |
| box-turn/ | 5 | f92de631d | SimBox: the functions for World's sites (Simulation, 2026-12-01) (not committed) |
| gw1b-golden/ | 2 | 57ad64542 | Plan: GW1b's one golden re-record (A-CODE-02), with the planet flip last |
| meters-zero/ | 3 | cf17c9f6e | Parked: the old meters change nothing; the comeback for both (A-ENERGY-05) |
| replay-sizes/ | 2 | 4a9858db0 | Parked: a replay of a sized planet plays anywhere (support for World's five planet sizes) |
| replay-world/ | 2 | 69ef64873 | Parked: a replay of the default world names its planet (the companion to World's a-world-01) |
| size-host/ | 3 | ff2b3fb32 | The planet size through the host: the planet made ahead and New match (Simulation, 2026-11-26) |
| xplat-text/ | 3 | bce578a7e | Parked: text the golden hashes reads the same on every platform (main red after GW1b, CI run 45 |

**audio** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| held-when-blocked/ | 2 | 04f9b9649 | Park: hold cues while the browser holds the sound back (Audio and Music, 2026-11-14) |
| snap-sounds/ | 15 | da14c0336 | Parked: the snap's sounds (Audio and Music, 2026-12-02) (not committed) |

**camera** (21)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| a-camera-01/ | 2 | d83c38dd6 | Parked: the camera Orb played on 9 November, as main's data (A-CAMERA-01) |
| a2-split-line/ | 3 | cb0dc8b82 | Parked: the player's split line, later / standard / sooner (a2-split-line) |
| cd04/ | 2 | 0e3b7db3b | Parked: the audit's CD-04, camera half (cd04) |
| clip-scenes/ | 3 | 0208852ea | Parked: Camera's beam duel and film camera for Orb's clip kit |
| cross-ko/ | 2 | a8bc66e25 | Parked: the KO shot and a finished fight's winner in a 2v2 (cross-ko) |
| gw1b-chase-measure/ | 2 | 8ab87d982 | Parked: chase_rush reads the chase as it's drawn (gw1b-chase-measure) |
| gw1b-handover-ease/ | 2 | 6c54231b9 | Parked: a shot's handover eases the outgoing pane (gw1b-handover-ease) |
| gw1b-keep-human/ | 2 | b1dbda29f | Parked: the one view aims for its human when the drawn zoom lags (gw1b-keep-human) |
| gw1b-landing-c1/ | 2 | 240aeb72a | Parked: the GW1b landing review's Camera items (gw1b-landing-c1) |
| gw1b-split-sweep/ | 2 | 94d1181f5 | Parked: split_sweep on the GW1b stack (gw1b-split-sweep) |
| gw1c-door-holds/ | 2 | fbf33d4c9 | Parked: the slam's door holds, and the merge goes on from the picture on the screen (gw1c-door- |
| gw1c-keep-human-vertical/ | 2 | 81ef4e6c5 | Parked: the one view keeps the human in frame up and down too (gw1c-keep-human-vertical) |
| lag-in-pane/ | 18 | dd50a7fca | lag-in-pane: in a split, a followed fighter stays on his own side of the divider (not committed) |
| opening-keep/ | 45 | 7b3245021 | opening-keep: the one view keeps both fighters inside its edges in the match's first seconds (not committed) |
| own-pane/ | 3 | 8ab87d982 | Parked: the player always sees himself, counted from the split's first tick and in the real sce |
| push-cap/ | 2 | 6eec6a753 | Parked: the blow push inside the zoom's comfort limit (push-cap) |
| reset-frame/ | 2 | d605de5ae | Parked: a new match's first frame stands on its own ground (reset-frame) |
| split-sweep-energy-pins/ | 2 | b77a59c21 | Parked: split_sweep's two pins for the energy model on (split-sweep-energy-pins) |
| split-vision/ | 3 | 3c9005ac4 | Split vision: two parks (Camera, 2026-11-01) |
| swing/ | 23 | 3c9005ac4 | The swing's camera: six parks (Camera, 2026-10-31) |
| vkeep/ | 2 | 4890bdd9f | Parked: the one view keeps both fighters in height (vkeep) |

**combat** (5)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| choreo/ | 1 |  |  |
| launch/ | 3 |  |  |
| nine-cells.md | 1 |  | The nine cells: a pool for every cell of the brawl |
| sig-martial/ | 3 | 17ae5e1f9 | sig-martial: the martial signature's content, as data (not committed) |
| stick/ | 12 | bf8ec5dfd | The right stick's content (pitch 4a), parked (not committed) |

**controls** (18)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| b-no-beam/ | 3 | 6eec6a753 | b-no-beam (park, recut on c7b0414b) |
| beam-aim/ | 2 | d5582dbda | beam-aim: the beam's aim holds, and the throw carries it (Controls, 2026-11-01) |
| charge-lost/ | 2 | 6a30b4c9c | charge-lost (park, on 592a807b) |
| chord-full-send/ | 2 | 4890bdd9f | chord-full-send: a chord is the biggest press, and the full send's haptic (Controls, 2026-11-07 |
| dash-handover/ | 2 | 6eec6a753 | dash-handover (park, on 3aaf0df3) |
| dodge-held/ | 2 | d5582dbda | dodge-held: the intent bit for the LT take-back (Controls, 2026-11-06) |
| first-pad/ | 2 | d5582dbda | first-pad: one person's first press takes player one (Controls, 2026-11-01) |
| flick-kept/ | 2 | 091dfac94 | flick-kept (park, on 4890bdd9) |
| flight-strike-b/ | 2 | 4890bdd9f | flight-strike-b: LT + B stays B when the flight strikes are on (Controls, 2026-11-07; re-cut on |
| impact-haptics/ | 2 | d5582dbda | impact-haptics: the five rumble picks that were missing (Controls, 2026-11-06; job 3 of the con |
| inert-knock/ | 2 | 6eec6a753 | inert-knock (park, on 4b090e10) |
| landing/ | 3 | d5582dbda | landing: every Controls park and switch Orb's page has, on HEAD (Controls, 2026-11-06; job 1 of |
| refusal-knocks/ | 2 | 4890bdd9f | refusal-knocks: the pad's refusal knock reads Encounter's new reasons and knocks only real refu |
| refusals/ | 2 | d5582dbda | refusals: every press answered, Controls' part (Controls, 2026-11-06; job 4 of the controller-v |
| stage-haptics/ | 2 | d5582dbda | stage-haptics: the charge stages and the throw, felt on the pad (Controls, 2026-11-01) |
| stall-keep/ | 2 | d5582dbda | stall-keep: no input lost in a stall (Controls, 2026-11-06; job 2 of the controller-vision brie |
| stick-feel/ | 10 | d5582dbda | Parked on top: the stick's feel (haptic kinds for pitches 1 and 3), the landing rule check, the |
| strike-fast-settle/ | 2 | 9f870f82c | strike-fast-settle (park): a full flick is read on the tick it passes the line, behind a trial (not committed) |

**director** (36)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| b-one-rule/ | 2 | 3c9005ac4 | Parked: one rule for B |
| beam-aim/ | 2 | 3c9005ac4 | Parked: a beam fires where the stick aims |
| beam-aim-throw/ | 2 | 0fe60eaa2 | Parked: a stick throw that fired no beam doesn't aim the next one (the third stray beam; GW1b r |
| beam-hold/ | 2 | 3c9005ac4 | Parked: holding a beam, he barely moves |
| beam-still/ | 2 | 3c9005ac4 | Parked: he stays still, and letting go fires |
| brink-close/ | 4 | f0277833c | Parked: brink-close (window 5) (not committed) |
| candidates-heights/ | 2 | 3c9005ac4 | Parked: a building's height is only asked when the choice reaches it |
| charge-armour/ | 2 | 3c9005ac4 | Parked: a charged attack has B's armour |
| charge-close/ | 2 | 3c9005ac4 | Parked: a released charge closes the gap |
| chase-air/ | 2 | 3c9005ac4 | Parked: a catch holds him up, and a tap at his landing lands as he gets up |
| chase-carry/ | 2 | 3c9005ac4 | Parked: the chaser carries his speed through the catch |
| chase-tap/ | 4 | 3c9005ac4 | Parked: the chase after a launch, by a plain tap |
| floorlift-rise/ | 2 | 90889dd61 | Parked: floorlift_check reads World's floor-rise rule (GW1b, with the GW1b riders) |
| ground-settle/ | 2 | 3c9005ac4 | Parked: a body on the ground digs or stops |
| gw1b-director-checks/ | 2 | 74c03fdb7 | Parked: the six director checks GW1b broke on main, and bark_reads_check at a third of its time |
| idle-match/ | 2 | c3507bfcc | Parked: a foe who doesn't fight back |
| index-stage/ | 2 | 6a61d9732 | Parked: knock_wall_check and walk_check stage from the buildings index; gw1a-pins' two world pi |
| launch-cone/ | 2 | 653f0046c | Parked: every aimed launch stays inside the blow's 20° cone (GW1b rider, on wall-cone) |
| outside-blow/ | 3 | 3c9005ac4 | Parked: a blow from outside, and a beam that stops on someone else (2v2 steps 2a and 2b) |
| press-wait/ | 2 | 3c9005ac4 | Parked: a press waits for the blow in hand, and a hold builds while it waits |
| ratchet-roster/ | 4 | 3c9005ac4 | Parked: my files name the exchange and the rival in one place (the two-fighter ratchet) |
| s476-w5/ | 2 | 8ed310102 | Parked: two of Encounter's CI checks on s476 (the window-5 landing) (not committed) |
| slip-arrive/ | 3 | 6a30b4c9c | Parked: the arrival eases a tapped LT's slip, and holds a tap at striking distance as today |
| snap/ | 3 | a48b3375f | Parked: the snap and its rules, on the gravity well (not committed) |
| snap-escape-chase/ | 3 | 317c4eb61 | Parked: an escape miss carries the attacker on (on top of s473) (not committed) |
| stance-circle/ | 2 | 3c9005ac4 | Parked: LT + Y in reach is the circle |
| stick-pend/ | 2 | 3c9005ac4 | Parked: a stick strike follows its request, a swept hold becomes the charge, and a flick builds |
| stick-steal/ | 2 | 3c9005ac4 | Parked: the stick steals his run (a scratch switch, for QA's arm) |
| stray-beams/ | 4 | 7b1198594 | Parked: the two stray beams from Orb's 9 November play (GW1b riders) |
| sure-reach/ | 2 | 3c9005ac4 | A sure blow keeps to contact.reach (Encounter, 2026-10-30) |
| swing-pair/ | 2 | 3c9005ac4 | Parked: no jolt on a launch swing's tick, and brawl swings capped at 40% of the big ones |
| swing-plan-cost/ | 2 | 3c9005ac4 | Parked: a swing's plan and offer, for less, with the same answers |
| two-fights-end/ | 3 | 3c9005ac4 | Parked: a finished fight's winner goes to the other one, and the brink's call (2v2 steps 3 and |
| two-fights-join/ | 2 | 3c9005ac4 | Parked: the sends that bring the fights together (2v2 step 4) |
| wall-cone/ | 3 | 06e5e8c30 | Parked: a knock aims only at a wall inside its 20° cone, nearest by true distance (GW1b rider) |
| zip-chain-refund/ | 2 | 7d942f58e | Parked: a chained flight strike stopped on its first tick gets its ki back (not committed) |

**narrative** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| opponent_grounds.json | 1 |  |  |
| place_names.json | 1 |  |  |

**qa** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| pileon-read/ | 4 |  |  (not committed) |
| w6-read/ | 2 |  |  (not committed) |
| w8-read/ | 4 |  |  (not committed) |

**rendering** (25)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| 2026-10-31a-tile-ground/ | 2 | 3c9005ac4 | Parked: the tile ground in the real game (`2026-10-31a-tile-ground`) |
| 2026-11-01a-far-tiles/ | 2 | 3c9005ac4 | Parked: far tiles asked for before the camera gets there (`2026-11-01a-far-tiles`) |
| 2026-11-01b-water-sheet/ | 2 | 3c9005ac4 | Parked: the gen 3 water sheet with water's A1 (`2026-11-01b-water-sheet`) |
| 2026-11-01h-store-bowls/ | 2 | 3c9005ac4 | Craters are drawn on the tile ground |
| 2026-11-01i-crater-scar-look/ | 2 | 3c9005ac4 | Art's crater and scar looks |
| 2026-11-01j-sheet-from-below/ | 2 | 3c9005ac4 | The water sheet isn't drawn from below |
| 2026-11-01k-foot-walls/ | 2 | 3c9005ac4 | A building's foot on the tile ground |
| 2026-11-01m-building-plan-depth/ | 2 | 3c9005ac4 | A building's depth from its plan on the tile ground |
| 2026-11-01n-hole-depth-as-drawn/ | 2 | 3c9005ac4 | The building shader's depth tests read the depth as drawn |
| 2026-11-01o-ice-value/ | 2 | 3c9005ac4 | Ice no brighter than the beam |
| 2026-11-01p-tile-pool/ | 2 | 3c9005ac4 | A tile in use is never evicted, and the pool fits two panes |
| 2026-11-01r-fill-slice/ | 2 | 3c9005ac4 | The fill's slice follows the frame's room |
| 2026-11-01v-lake-water-coarse/ | 2 | 3c9005ac4 | Lakes keep their water on the coarsest tiles |
| 2026-11-01x-tile-frame/ | 2 | 3c9005ac4 | The tile ground's frame does less while the view turns |
| 2026-11-01y-crowd-run-ground/ | 2 | 3c9005ac4 | A running figure reads the ground less often on the tile ground |
| 2026-11-01z-sweep-by-view/ | 2 | 3c9005ac4 | The building sweep goes by what the camera can see on the tile ground |
| 2026-11-02a-fill-floor/ | 2 | 3c9005ac4 | The tile fill's least slice halves, with World's water-read |
| 2026-11-02c-burnt-charcoal/ | 2 | 3c9005ac4 | A burnt-out glass wall is charcoal on the tile ground, not black |
| 2026-11-02d-shadow-on-slope/ | 2 | 3c9005ac4 | A fighter's shadow lies along the slope on the tile ground |
| 2026-11-02e-ratchet-list/ | 2 | 3c9005ac4 | The tile ground and the planet view read the fighter list |
| 2026-11-02g-inside-rooms/ | 2 | 3c9005ac4 | A building's inside reads as rooms on the tile ground, not black blocks |
| crater-store/ | 2 | 4890bdd9f | The store's craters drawn once, where they lie (the ripples, most likely) |
| globe-default/ | 2 | ae41bc06b | The globe ground on by default (A-RENDER-01) |
| ground-read-nolift/ | 3 | 352ef0457 | ground-read-nolift: the picture's ground reads in flattened craters skip the floor's lift where (not committed) |
| inset-first-sweep/ | 3 | 115bcc1f7 | inset-first-sweep: Camera's strip sweeps the buildings by its view cap from its first frame (not committed) |

**sim** (4)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| blast-cost/ | 112 | a0cea3f85 | Blast cost: the sim's own work in a blast that fells buildings (Simulation, 2026-12-03) (not committed) |
| ceil-flatten/ | 19 | da243739a | The planet's ceiling over a levelled floor (Simulation, 2026-12-04) (not committed) |
| lob-buildings/ | 2 | 7768828d1 | A lob over real buildings: two check rows and a finding (Simulation, 2026-12-02) (not committed) |
| well/ | 4 | 6b7435e65 | The gravity well for main, behind a switch (Simulation, 2026-12-02) (not committed) |

**tools** (35)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| apply-anim-clinch.cjs | 1 |  |  |
| apply-art-city-looks.cjs | 1 |  |  |
| apply-beat-cues-rework.cjs | 1 |  |  |
| apply-fighter-bench.cjs | 1 |  |  |
| audio-proof-tripwire/ | 2 | aea2488ed | Park: the --audio-proof safeguard in the route scan (Tools, 2026-11-25; EP's yes) |
| biomes-world-cases/ | 2 | 6bde912b3 | biomes-world-cases (park, Tools, 2026-11-21; the EP's order, review B-10) |
| box-turn-ci-line/ | 2 | a3d067c4e | box-turn-ci-line: CI runs the box turn check (not committed) |
| ci-kick-check/ | 2 | 3c9005ac4 | ci-kick-check (Tools, 2026-11-01): the kick check's CI step, landing WITH the kick |
| first-run/ | 2 | 2b3724831 | Park: the one-click first run, for Orb (Tools and Performance, 2026-11-23; path to Alpha 1, job |
| flash-capture-city-scenes.patch | 1 | 7764929c6 |  |
| flash-capture-dummy-ring-launch.patch | 1 | 62dc79461 |  |
| flash-capture-legal-scenes.patch | 1 | 47f402cb5 |  |
| flash-capture-merge-zoom.patch | 1 | 7b0d03cf2 |  |
| flash-capture-page-flags.patch | 1 | 91b3722f6 |  |
| flash-capture-reduce-flashing.patch | 1 | 0654a2e2d |  |
| flash-capture-signature-rt.patch | 1 |  |  |
| flash-capture-slots.patch | 1 | 1505f4a0f |  |
| flash-split-fix/ | 2 | d168a518c | flash-split-fix (park, Tools, 2026-11-21) |
| locked-record/ | 2 | 63e088a93 | locked-record: the release check takes a one-mode reading only for a locked build (not committed) |
| package-refuse-extras/ | 2 | 0ab6d5e81 | package-refuse-extras: nothing added to the package, folder or archive (RL-320; A2 job 4) (not committed) |
| pin-child-readings/ | 2 | 3c9005ac4 | pin-child-readings (Tools, 2026-10-30): the words-only child of the pin, the four readings, the |
| pkg-net-lock/ | 3 | fa55de726 | pkg-net-lock: the package check and the LAN group (not committed) |
| power-page/ | 3 | 4890bdd9f | Parked: the energy model on Orb's page, the travel slider (Tools' verification of Simulation's |
| prove-a-build/ | 3 | 2b3724831 | Park: the "prove a build" kit (Tools, 2026-11-23; path to Alpha 1, job 7) |
| split-line-row/ | 2 | 024e1cf37 | split-line-row: split_line_choice leaves the trial list (not committed) |
| strike-fast-settle-grant/ | 2 | 8de5aeb44 | strike-fast-settle-grant: the Tools half of the faster flick reading, behind a trial switch (not committed) |
| well-grant/ | 2 | 42164288a | well-grant: the Tools half of the gravity well, re-cut with its CI line (not committed) |
| windows-local/ | 2 | f391fec4f | A-TOOLS-13 on the owner-private route: the Windows build made and started on a Windows runner ( |
| world-schema-cases/ | 2 | 419fefbc1 | Invalid cases for World's biomes-sizes schema (GW1c; Tools, parked 2026-11-14, split 2026-11-21 |
| xref-art.js | 1 |  |  |
| xref-beat-cues.js | 1 |  |  |
| xref-brawl-cues.js | 1 |  |  |
| xref-brawl-keys.js | 1 |  |  |
| xref-brunt.js | 1 |  |  |
| xref-lanes.js | 1 |  |  |

**vfx** (17)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| aura-near/ | 2 | 17e776976 | aura-near: box 60, for the looks that stay close to the body (not committed) |
| aura-reach/ | 2 | a5d561f82 | aura-reach: the sparks look only where a spark can be (not committed) |
| beam-buckle/ | 4 | 3c9005ac4 | Parked: the losing beam buckles (VFX, 2026-10-23, on HEAD 6ef1e3f1) |
| beam-front/ | 3 | 3c9005ac4 | A beam's front, in the beam's language: a look at three speeds, built behind the heads' switch (not committed) |
| clash-look/ | 4 | 3c9005ac4 | The beam clash's air (VFX): re-cut on main 2026-11-01, flash reads in, ready for the gate (not committed) |
| clash-press/ | 2 | 3c9005ac4 | The clash press: two beams shoving at the point (VFX, 2026-11-01): parked, private look (not committed) |
| crater-refused/ | 2 | 960d5a28e | Park: crater-refused (VFX, 2026-11-23, finished 2026-11-25): READY, applies last on the GW1c st |
| flight-lines/ | 3 | 3c9005ac4 | Flight lines (VFX): built behind a switch, off by default, gates passed on the whole stack (202 (not committed) |
| ghost-tally-parts/ | 3 | 17c29ad03 | Park: ghost-tally-parts (VFX, 2026-11-21; GW1b, Rendering's find) |
| meteor-trail/ | 3 | 3c9005ac4 | The meteor trail, built behind its own switch (VFX, 2026-10-31): parked for the EP's gate (not committed) |
| other-fights/ | 2 | 3c9005ac4 | The other fight's effects, 2v2 (VFX, 2026-11-02): built read-only on Animation's view, host-pus (not committed) |
| peak-floor/ | 2 | 3c9005ac4 | Meteor trail: peak-width floor, who may burn, crack heights (VFX, 2026-11-01): built and checke (not committed) |
| perf-level/ | 3 | 3c9005ac4 | The VFX profile and the Performance level (VFX, 2026-11-01): parked for the EP's gate (not committed) |
| ratchet-meteor/ | 2 | 3c9005ac4 | The two-fighter ratchet in `meteor.gd` (VFX, 2026-11-02): a one-line park (not committed) |
| register-reduced-reset/ | 3 | 7b155321d | register-reduced-reset (VFX, 2026-11-26): the flash register is on the reduced budget from tick |
| shared-register/ | 2 | 4890bdd9f | Park: shared-register (VFX, 2026-11-07; Legal RL-249 (1) to (6)) (not committed) |
| struggle-ring/ | 2 | a8bc66e25 | The struggle's ring and its end, from World's cues (VFX, 2026-11-07): built on main, off with W (not committed) |

**world** (10)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| beam-grid/ | 2 | a8bc66e25 | beam-grid: a beam that plays is sampled once at each point of a fixed grid (World, 2026-11-02) |
| box-turn-world/ | 2 | b4b50b3ac | Park: World's part of box-turn (World, 2026-12-01; EP's brief; on top of `docs/architecture/pen (not committed) |
| crater-flatten-on/ | 4 | fbfdd8b70 | Park: the crater floor is levelled (the flatten switch on), with the review's two flaws fixed ( (not committed) |
| far-streets/ | 2 | e61d3bc38 | Park: far towns' streets turn to the starting line, and overlaps are judged as the view draws t (not committed) |
| field-subcap/ | 3 | 68342e80d | Park: a size cap on the field's sub-node tables (World, 2026-11-26) |
| lake-dig/ | 4 | 89106312e | Park: the lake dig, GW2 (World, 2026-11-20; GD's section 4b ruling: no walls; Game Design's `mi |
| lake-places/ | 5 | 89106312e | Park: lakes undrawn and fighters standing in the air over them (World, 2026-11-20; EP order, fr |
| lake-shore/ | 3 | 89106312e | Park: no lake's water begins above its shore (World, 2026-11-20; EP, from Animation's edge numb |
| planet-sizes/ | 3 | 85b2b9b2c | Park: five planet sizes (World, 2026-11-13; A1 brief item 2; Orb: "five different planet sizes" |
| power-world/ | 3 | a8bc66e25 | power-world: the power model, World's half (World, 2026-11-02) |

## Landed: the patch reverse-applies to main (proved) (77)

**accessibility** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| pseudo-report-clean/ | 2 | 8438e5e16 | Park: the pseudo-locale leaves the log cleaner's patterns alone (Accessibility, 2026-12-03) (not committed) |
| v5-legend-contrast/ | 3 | 0949300a3 | Park: V5, plate and legend text holds 4.5:1 over any scenery (Accessibility, 2026-12-02) (not committed) |

**animation** (5)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| air-brake-looks-schema.patch | 1 | 4890bdd9f |  (not committed) |
| flight-strikes-schema.patch | 1 | a8bc66e25 |  (not committed) |
| gw1b-pins/ | 6 | e5c054927 | GW1b pins: the water-stance row holds the hand-made arena too (Animation, 2026-11-21, parked) |
| step-up/ | 6 | b7b3c57d0, bd362be5d | Step-up: the landing crouch's opening frames when a floor lifts a fighter (Animation, 2026-11-2 |
| stick-pre-ratchet.patch | 1 | 3c9005ac4 |  (not committed) |

**architecture** (3)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| floor-rise-unpin/ | 2 | 878abcee5 | Parked: parity's lake row takes the dash again (the companion to World's floor rise, GW1b) |
| gw1b-energy/ | 4 | 701cf6767, b099e7fb8, a28b3c0ca | Parked: Game Design's addendum for GW1b (flight 3,500, the close times, travel 1.5, every meter |
| spell-fade/ | 3 | 249759622, a0100b3eb | F7 (a): no wear fades during a running spell (Simulation, 2026-12-02) (not committed) |

**art** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| gw1a-biomes/ | 2 |  | Art: the 9 November tundra colours (GW1a) |

**audio** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| gw1b-recut/ | 2 | 36a615e23 | Park: world_check pins the arena for GW1b (Audio and Music, 2026-11-21) |

**camera** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| gw1a-pins-2/ | 2 | b77a59c21 | Parked: split_sweep under GW1a's whole data (gw1a-pins-2) |
| land-release/ | 2 | 4890bdd9f | Parked: a hard landing counts as a release in the launch checks (land-release) |

**combat** (5)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| gw1a-rows/ | 2 |  | gw1a-rows: Combat's two data rows for GW1a (A-COMBAT-14) |
| new-finisher-words/ | 3 | 5fc9af2fa, bd2cbcd5a | new-finisher-words: the Empress's and the Cyborg's finisher shapes, re-cut to today's rules (not committed) |
| protagonist-dmg/ | 2 | 406078ec7 | protagonist-dmg: the Protagonist's damage equal to the Rival's (not committed) |
| recipes-notes/ | 2 | 5b267f276 | recipes-notes: two stale notes in recipes.json, and two marks confirmed from the code (not committed) |
| split/ | 8 | 0914d566c | The split: what lands in one commit |

**controls** (4)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| lt-take-back-claw/ | 2 | d5582dbda | lt-take-back-claw: the claw check for the flight strike's LT take-back (Controls, 2026-11-06; j |
| pad-brace/ | 2 | 4890bdd9f | pad-brace: brace_key bound on Arena, so "Button only" never strands a pad player (Controls, 202 |
| queue-20/ | 1 | d5582dbda |  |
| stray-beams-input/ | 2 | 2dd33c0db | stray-beams-input (park, re-cut 2026-11-21 on main 61248961 plus Encounter's stray-beams re-cut |

**director** (11)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| arrival-clamp/ | 2 | bfaadd728 | Parked: the arrival only takes speed away (window 5, golden) (not committed) |
| beam-trial-row/ | 2 | 83c35e536 | Parked: beam_trial_check's dash-out row, re-based (not committed) |
| bounce-count/ | 2 | 780816922 | Parked: Orb's ping-pong bug, counted (the GW1b review's B-19) |
| brawl-exit/ | 3 | 8f2b6b25f, fec033ca0 | Parked: the computer's brawl exits (window 5, golden) (not committed) |
| brawlexit-required/ | 3 | acb367936 | Parked: brawlExit is required in ai.json's schema (Tools' grant) (not committed) |
| easy-nohuman/ | 2 | c4fd0a3ae | Parked: Easy's noHuman pace, 27 → 12 (not committed) |
| gw1b-riders/ | 2 | 9f745ea19 | Parked: Encounter's three GW1b riders |
| two-fights-read/ | 2 | 3c9005ac4 | Parked, for QA: the 2v2 read (two_fights_read.gd) |
| two-fights-swing/ | 2 | 3c9005ac4 | Parked: the swing director's memory is the line's, one copy (2v2 step 1) |
| x17-ai-inputs/ | 2 | 564eae942 | Parked: X-17 for A2, the computer uses only inputs a player has (not committed) |
| zip-straight-ticks/ | 2 | 3d2d19560 | Parked: a flight strike's straight way in gets all its moving ticks (window 5, golden) (not committed) |

**rendering** (11)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| 2026-11-01c-fighters-at-sea/ | 2 | 3c9005ac4 | Fighters at sea read clearly |
| 2026-11-01g-citizens-feet/ | 2 | 3c9005ac4 | Citizens stand on the tile ground |
| 2026-11-01l-no-base-past-line/ | 2 | 3c9005ac4 | No kept base past the fight's line |
| 2026-11-01q-coarse-first/ | 2 | 3c9005ac4 | The fill takes the coarsest level first |
| 2026-11-01t-tundra-strata/ | 2 | 3c9005ac4 | Tundra's rock carries strata lines |
| 2026-11-01u-rock-edge/ | 2 | 3c9005ac4 | The rock's edge follows the hill, not the grid |
| 2026-11-02b-rubble-stones/ | 2 | 3c9005ac4 | The rubble on the tile ground is small stones, not big grey squares |
| load-pace/ | 2 | 3c9005ac4 | Parked: a planet's load runs slices until 14 ms of a frame has gone |
| strip-arena/ | 2 | 8d8c05120 | Strip-ground checks keep the hand-made arena under GW1b's world flip (checks-only, for GW1b) |
| warm-clash-meteor/ | 2 | ae3401995 | warm-clash-meteor: the boot warm-up names the clash, meteor-trail and blast-head shaders (A-REN (not committed) |
| window-display/ | 2 | 56de8b104 | The game's window: full screen on a desktop, a Window row to change it (A-PERF-08) |

**sim** (5)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| frame-most/ | 2 | 684826568 | frame_check: "most columns" means more than half (Simulation, 2026-12-02) (not committed) |
| lob-peak/ | 3 | 75c40ac33, bb613282f | The lob over the roofs (Simulation, 2026-12-02) (not committed) |
| s476-memo/ | 23 | eb596367b | s476: memo_check's planet-12 fight (Simulation, 2026-12-04) (not committed) |
| well-latch/ | 2 | 301022841 | The well's latch through a capped or committed snap (Simulation, 2026-12-02) (not committed) |
| wind-rest-in-exchange/ | 2 | 94f59cb94 | The wind rests in an exchange at a quarter (Simulation, 2026-12-03) (not committed) |

**tools** (19)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| anim-hold-w-schema/ | 2 | 3c9005ac4 | anim-hold-w-schema (Tools, 2026-10-31): two cases for Animation's `hold_w` |
| audit-out/ | 3 | 80a441240 | Builds on this PC that hold the audit files (not committed) |
| brinkhunt-close-key/ | 2 | 0fd1d8c97 | brinkhunt-close-key: the schema for levels.*.brinkHunt.close (not committed) |
| ceil-flatten-ci/ | 2 | 3faf45747 | ceil-flatten-ci: CI runs field_static_check's ceiling control (not committed) |
| escape-carry-cases/ | 2 | d0f307f2a | escape-carry-cases: self-test cases for `bands.escapeCarry` in interrupts.json (not committed) |
| flash-capture-collapse-lanes.patch | 1 | e93511f39 |  |
| l10n-ci-line/ | 2 | e980874f1 | l10n-ci-line: CI runs the text tools (not committed) |
| landing-schemas/ | 2 |  | Landing schemas (Tools, 2026-11-02): two schema lines the landing tree's validate asked for |
| lob-keys-cases/ | 2 | ab37f297b | lob-keys-cases: self-test cases for `ballistic.lob` in shots.json (not committed) |
| nightly-rl212/ | 2 | 3c9005ac4 | nightly-rl212 (Tools, 2026-10-30): Legal's RL-212 tripwires and the clash clip in the nightly |
| report-clean-known/ | 2 | a55cb3845 | report-clean-known: the schema for the game's mirror of the known names (for UI's report zip) (not committed) |
| rushcity-repin/ | 4 | 76cd8a9b7 | rushcity-repin: the two rushcity nightly windows after window 4 (not committed) |
| s06-page-words/ | 2 | 1a93a3057 | S-06: the page build tool dropped every match word after GW1a (Tools, parked 2026-11-21) |
| sig-martial-grant/ | 2 | 7eb6490a3 | sig-martial-grant: the schema for Combat's sigMartial, re-cut by Tools (not committed) |
| snap-ci-line/ | 2 | 2229276e7 | snap-ci-line: the CI line for the snap rules check (not committed) |
| step-up-cases/ | 2 | c4f580002 | Review of Animation's step-up schema grant, with its cases (GW1b; Tools, 2026-11-20) |
| wall-cone-cases/ | 2 | 407c073f8 | Review of Encounter's wall-cone schema grant, with its cases (GW1b; Tools, 2026-11-14) |
| windows-local-fix/ | 2 | 5bf9ff464 | windows-local-fix (park, Tools, 2026-11-21) |
| windows-local-fix-2/ | 2 | 575bf0930 | windows-local-fix-2 (park, Tools, 2026-11-21) |

**ui** (2)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| h7-split-words/ | 1 |  |  (not committed) |
| report-zip/ | 4 |  | report-zip (UI & UX, 2026-12-02; A2 criterion 4; Legal RL-343, RL-344): SAVE REPORT writes the (not committed) |

**vfx** (5)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| beam-shove/ | 2 | 3c9005ac4 | The beam shove: a hit on `beam_shove` (VFX, 2026-11-01): built, checked, off with a data key (not committed) |
| clash-steady/ | 2 | c184b2902 | clash-steady: the clash's ring figure stops being thrown about under Reduce flashing (not committed) |
| gw1b-pins/ | 2 | aebda66a5 | Park: gw1b-pins (VFX, 2026-11-21): effects_check and hash_check on the GW1b stack (the planet i |
| planet-sizes-meteor/ | 2 | 16d4ac837 | Park: planet-sizes-meteor (VFX, 2026-11-14): World's grant, re-cut with the check |
| struggle-ring-shape/ | 2 | 4890bdd9f | Park: struggle-ring-shape (VFX, 2026-11-07) (not committed) |

**world** (1)

| Park | Files | Commit that proves it | Note |
| :--- | ---: | :--- | :--- |
| lake-rec-first-build/ | 2 | 3705737f7 | Park: the first match a process lays has the same lakes as every later one (World, 2026-12-02; (not committed) |
