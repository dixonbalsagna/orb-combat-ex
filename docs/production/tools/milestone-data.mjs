// Static text for the milestone tracker, taken from the audit's path to Alpha
// (docs/ep/alpha/audit-2026-11-13/04-path-to-alpha.md). The path is a recommendation:
// nothing in this file is a decision. Status lives in ../status.json, not here.
// When the path changes, change this file and rerun build-tracker.mjs.

export const GLOSSARY = [
  ['park', 'finished work waiting outside main (the project\'s main line of code) until the Executive Producer lands it'],
  ['gate', 'the Executive Producer\'s check before anything lands on main: the saved test results plus, for anything you can see, a side-by-side picture against the 9 November build'],
  ['golden window', 'a landing that changes the simulation\'s fingerprint; the saved reference matches are re-recorded and replays from earlier builds stop verifying. There are four (GW1 to GW4)'],
  ['fingerprint', 'a short number the simulation produces from a match; if a change moves it, the game plays differently'],
  ['switch row', 'one on/off setting in the build\'s switch list; 69 of 87 data rows differ between main and the build Orb played on 9 November (read by tools/preview/switch-diff.mjs; the audit\'s older count was 72 of 92 switch rows)'],
  ['spike', 'a small throwaway trial on a scratch copy that answers "how big is this really?" before anyone commits weeks to it; nothing from a spike lands'],
  ['row', 'one line of the audit\'s gap register (270 lines); a row is closed when its work is on main with a saved record'],
  ['X-nn', 'an exit criterion, such as X-29; "must pass" means the milestone cannot close without it, "first reading" means a failing number is the expected result this time'],
];

// Wave 1 and 2 as in docs/ep/sprints/A1-sprint.md.
export const MILESTONES = [
  {
    id: 'A1',
    title: 'Main is the game Orb plays',
    goal: 'A fresh copy of the repository, with one command, makes the Windows and Linux desktop builds of the game Orb played on 9 November; that build opens on a list of modes with a fighter pick and can be quit with the pad; and the biggest unknowns in the fight have each been tried small.',
    why: '69 of 87 data rows differ between main and the build Orb plays (the audit counted 72 of 92 switch rows), and 14,805 paths were uncommitted. Until this closes, every test describes a different game from the one being judged, so nothing later starts landing.',
    orbPlays: 'The first desktop build of their own game: a Windows program that opens on the left-panel menus, on the round planet, with the pad as Orb plays it and flight at 3500. The start menu lists the modes that exist today, lets each player pick a fighter, and has a Quit row.',
    tokens: '55M (the sprint adds about 12M for the planet, terrain, destruction and clipping scope)',
    weeks: '2 to 4',
    window: {
      name: 'GW1 "Main is the game"',
      rows: ['A-AI-05','A-AI-10','A-CODE-01','A-COMBAT-05','A-COMBAT-11','A-COMBAT-14','A-CONTROLS-02','A-CONTROLS-04','A-ENERGY-04','A-ENERGY-05','A-MODES-07','A-WORLD-01'],
      note: 'GW1a: the golden record is made first on the kept 9 November build\'s own data as the target; the switch groups land one owner at a time (pad, computer opponent, match-ending rules, round planet, camera, look, sound sets, left-panel menus), each with its own gate run and side-by-side; A-CODE-01 closes when main reproduces the target bit for bit. GW1b, straight after: the riders (backburnered meters set to zero, the two stray-beam fixes, the computer\'s perfect-block fix, flight 3500), then one re-record. GW1c, after GW1b: the planet scope Orb added (five sizes, terrain step 2, destruction, clipping), its own window. A-NET-05 (the build id in a replay) lands before the window.',
    },
    directors: 'Tools & Pipeline, Simulation & Engine, Encounter Systems, World & Environment, Rendering, Camera, Controls & Game Feel, UI & UX, Audio, Game Design, Combat & Choreography (spike S4), QA & Balance, Performance & Platform, Netcode (the replay\'s build id), Legal, Production Operations, the Executive Producer',
    exit: [
      ['X-29', 'must pass', 'One command and one CI run make the Windows and Linux builds from a commit, the solo game included; the build shows a version number; a changelog entry is written.'],
      ['X-33', 'must pass', 'The change-control rule and the ideas log exist and the playbook points to them; there is one backlog; the working tree is committed or deliberately ignored.'],
      ['X-27', 'first held here', 'A replay carries its build id; a replay from another build is refused with a plain message.'],
      ['Golden record', 'must pass', 'A golden record exists for the configuration Orb plays and the gates run with the switches as shipped (A-CODE-02); the 92-row switch table is reduced to rows that still describe a choice.'],
      ['X-17', 'first reading', 'Beams started by any input other than the right stick or RT + B, counted on Orb\'s saved play files and the scripted set. The aim is 0; the count is built here and must pass from A2.'],
      ['X-05', 'first reading', 'The mode smoke suite exists and has run solo and two players on one PC on Windows and Linux, from the menu, with a pad alone, to a result, a rematch and a quit.'],
      ['X-23, X-26, X-06', 'first readings', 'A frame record and loading times for the desktop build on Orb\'s PC; win rates at Easy, Medium and Hard for a scripted player on Orb\'s scheme, on the build\'s own packed data.'],
      ['Measuring tools', 'first (failing) readings', 'The tools for X-03 (move coverage), X-04, X-13 and X-16 exist and have each produced a first reading; the 1280 by 800 screen sweep exists and has produced stills of every menu.'],
      ['Planet scope (GW1c)', 'must pass', 'Five sizes selectable, each generates and plays; small, medium and big drawn and measured (tiny and huge per Orb\u0027s open answer); feet within 8 units of the drawn ground; the step 2 re-cut landed. Source: docs/ep/sprints/A1-sprint.md.'],
      ['Spikes S1 to S5', 'one page each', 'Each ends in one page: what was tried, what it cost, the size class now believed, and the question for Orb if there is one. S1 beam, S2 gravity well, S3 horde, S4 move table, S5 Linux picture.'],
    ],
  },
  {
    id: 'A2',
    title: 'Safe to hand out; two real Steam Decks have run it',
    goal: 'Every gate on the "before an outside tester plays" list is green on a commit, and two friends have each installed that build on a Steam Deck from the real restricted itch.io page with a key and a full draft of the tester guide, played 30 minutes with the Deck\'s own controls, run the one-press bench and sent back two files.',
    why: 'The Deck is the largest unknown the team cannot study alone: no Linux build has drawn a picture on real hardware and the frame rate is a guess. Learning it with four milestones left costs far less than learning it with one.',
    orbPlays: 'The same game as A1 (no rule changes, so A1 replays still play), now as the package a tester would get: a notice before play, the AI disclosure on the first screen, a report that saves from the pad on any PC, and a crash file if the game dies. Orb also does the ten-minute listening pass.',
    tokens: '34M (includes a 6M fix reserve for what the first tester round finds)',
    weeks: '2 to 4 (the top of the range is the wait for Orb\'s account actions and two friends\' evenings)',
    window: { name: 'none', rows: [], note: 'No rule changes: a replay saved on the A1 build still plays on A2\'s.' },
    directors: 'Camera, Rendering and VFX, Legal, Accessibility & Localization, Tools & Pipeline, Performance & Platform, UI & UX, Controls & Game Feel, Audio, QA & Balance, Community & Marketing. Working ahead for A3 behind switches: Encounter Systems, Simulation & Engine, Game Design, Netcode.',
    exit: [
      ['X-02', 'must pass', 'The list of gates exists and each has a saved record under docs/*/runs/<sha>/ for this commit, including the measurements on the globe ground that every played build uses.'],
      ['X-28', 'must pass', 'A forced crash on Windows and on Linux leaves a file, and the report folder picks it up.'],
      ['X-21', 'must pass', 'One press saves a report under 10 MB with nothing sent automatically; the file has been checked for account names and file paths; the code read finds nothing that sends data. (On the Deck, by the friend\'s file.)'],
      ['X-17', 'must pass', 'No beam started by anything other than the allowed inputs, on the saved play files and the scripted set.'],
      ['X-18, X-19', 'first real reading', 'Each friend\'s sheet comes back saying how long install took and where they got stuck. Not a pass yet; the guide is a draft.'],
      ['X-24, X-26', 'first real reading', 'A frame record and loading times from a real Deck, made by the one-press bench. This number decides whether "30 held, 40 as the aim" stands.'],
      ['X-30, X-31', 'must pass as a rehearsal', 'A dummy build is pushed to a restricted itch.io page on a Windows and a Linux channel, a key is claimed, an update is applied and the previous version is restored in one step; then the A2 build goes up, and A3\'s and A4\'s builds reach the two friends as updates.'],
      ['X-25', 'first reading', 'A two-hour soak on Windows and on Linux in CI, with memory growth recorded.'],
      ['X-07, X-20', 'must pass', 'A pad unplugged mid-match pauses with a plain notice and the two-pad checklist is signed; settings survive a real restart on Windows and Linux.'],
      ['X-34', 'started', 'The shot list is one data file; the render job has produced the first archive entry from the A1 and A2 builds.'],
      ['Three picture faults', 'each explained', 'Fighters sinking into the ground, three humps in a crater and the black diagonal line each have a still, a cause and an owner, or a written "cannot reproduce" with the replay used.'],
    ],
  },
  {
    "id": "NP",
    "title": "The next pre-alpha playable (Orb's list of 20 December)",
    "goal": "Orb and a friend play online or over LAN with the features Orb listed, working well.",
    "why": "Orb set it after playing: \"I want it working well, no rush, just make sure the next pre-alpha playable has these features\".",
    "orbPlays": "The next private build, with Orb 2 and Orb's friend.",
    "tokens": "not sized",
    "weeks": "no date (Orb: no rush)",
    "window": {
      "name": "none",
      "rows": [],
      "note": "Order: Game Design's ruling first (items 3 to 7), and Netcode's options page (item 1). Already in flight beside it: walls, world generation and the see-through work."
    },
    "directors": "Netcode, UI, Game Design, Combat, Encounter, Simulation, Animation, Controls, VFX, World, Performance, Tools, Legal, QA; Production Operations keeps the plan.",
    "exit": [
      [
        "NP-01",
        "must pass",
        "QA: two PCs on different home networks play a full Pile-On; LAN still hosts and joins; neither game drifts from the other. Waits on: Netcode's options page (server or not, and any cost, which is Orb's to approve); Legal."
      ],
      [
        "NP-02",
        "must pass",
        "QA: each player sets an aura before hosting or joining, sees the other's in the match, and finds it saved after a restart. Waits on: NP-01 for the online half."
      ],
      [
        "NP-03",
        "must pass",
        "QA: the host picks a number and the run ends after exactly that many waves; the joiner sees the same number. Waits on: Game Design's ruling."
      ],
      [
        "NP-04",
        "must pass",
        "QA: presses to fell an enemy and the length of a run sit inside Game Design's new numbers. Waits on: Game Design's ruling."
      ],
      [
        "NP-05",
        "must pass",
        "QA: a downed or falling enemy takes more hits, can be knocked about and then slammed down. Waits on: Game Design's ruling; walls in flight (ADD-A3-03)."
      ],
      [
        "NP-06",
        "must pass",
        "QA: over many scripted hits, no enemy struck in the air drops straight down. Waits on: Game Design's ruling; walls in flight."
      ],
      [
        "NP-07",
        "must pass",
        "QA: both players fire beams and charge-up attacks in Pile-On on a pad, and they hit the enemies. Waits on: Game Design's ruling."
      ],
      [
        "NP-08",
        "must pass",
        "QA: host and join a big planet: both reach the match, and the wait is timed. Waits on: World and Performance; the world-generation work in flight."
      ],
      ["NP-Q1","must pass","QA's smoke pass on the built copy finds nothing that stops play."],
      ["NP-Q2","must pass","Every visible change has passed its look gate (side by side with the reference)."],
      ["NP-Q3","must pass","Orb and Orb 2 play a full run over the LAN and one online, and call it good. Before the friend gets it: every row of docs/legal/friend-copy-checklist.md."]
    ]
  },
  {
    id: 'A3',
    title: 'The fight\'s new rules, and LAN inside the game',
    goal: 'In one normal match a player aims a beam with the stick and the other dodges it by moving off its line, both signatures fire from Orb\'s inputs, stamina, energy and body work as one loop, the pull into a close fight exists, and a second PC joins from a Host or Join row instead of a folder of shortcuts.',
    why: 'These are the blockers with the widest reach: the move table, transformations, the computer\'s play and every balance band sit on these rules. They share one golden window so the fingerprint moves once, and they are attacked early so that a beam rework or gravity well twice its class is known in week 5, not week 10.',
    orbPlays: 'The first build with new rules to press. Solo and two players on one PC as before; LAN 1v1 with the second PC started from the menu, with rematch and back to menu.',
    tokens: '53M',
    weeks: '3 to 5 (the milestone most likely to overrun)',
    window: {
      name: 'GW2 "The fight\'s rules"',
      rows: ['A-COMBAT-01','A-COMBAT-02','A-COMBAT-03','A-CONTROLS-05','A-ENERGY-01','A-ENERGY-03','A-ENERGY-10','A-WORLD-03','A-WORLD-04','A-WORLD-07','A-WORLD-10'],
      note: 'The terrain rows ride in this window because World and Rendering are free while the fight teams work. Stop rule: if the gravity well\'s first cut is not playable at A3\'s midpoint, A3 ships its size and zones only and the snap moves to GW3, without holding the beam or the stamina loop.',
    },
    directors: 'Encounter Systems, Simulation & Engine, Game Design, Controls & Game Feel, World & Environment, Rendering, Camera, VFX, UI & UX, Netcode, QA & Balance, Legal (the LAN ruling), Performance & Platform. Working ahead for A4: Combat & Choreography (move table), Game Design (horde page).',
    exit: [
      ['X-16', 'must pass', 'A scripted defender\'s sidestep makes the beam miss at three ranges.'],
      ['X-17', 'must pass', 'Beams and signatures from any input other than Orb\'s: 0, for the player and the computer, on the scripted set and on play files saved on this build.'],
      ['X-15', 'must pass (resized)', 'One page states the model; every energy, stamina and body number is data per fighter; the count of fighter-specific code in those systems is read here and must be zero from A4; no health bar; a still set shows health, energy and readiness can be read from the fighter at speed.'],
      ['X-13', 'partial, must pass', 'For: a lap, each stance, a beam aimed and dodged, both signatures, a launch, the gravity well\'s pull, a crater, a building damaged, bystanders scattering. The transformation line is first required at A4.'],
      ['X-14', 'first reading', 'The crater-width ratio between the top and base tier, and the skid trench growing with tier. Must pass at A4.'],
      ['X-08 (LAN 1v1)', 'must pass', 'Two Windows PCs: five full matches with no state mismatch; rematch and leave work; a pulled cable shows a plain notice on both PCs inside the agreed time; every status is on screen and not in the window\'s title.'],
      ['X-05', 'partial, must pass', 'The mode smoke suite passes for solo, two on one PC and LAN 1v1 on Windows, and for solo and two on one PC on Linux.'],
      ['X-03', 'reading only', 'The count of unanswered presses on this build, down from 30%.'],
      ['Gate list re-run', 'must pass', 'The gates on A2\'s list are re-run on this commit, because the new beam changes what is on screen.'],
    ],
  },
  {
    id: 'A4',
    title: 'Horde, teams, your own planet, the whole fighter',
    goal: 'All eight modes less the campaign can be started from the menu with a pad, played to a result, rematched and left; each fighter has a complete move table at the Alpha\'s bar and two forms beyond base.',
    why: 'This is where the game gets its breadth. The move table is the last big item on the critical path, so it starts as soon as the signature inputs are fixed.',
    orbPlays: 'Horde for one or two players; couch 2v2 and 2v2 alone with a computer partner; LAN 2v2; a planet set up from a seed and three dials; every held-button row doing its own thing.',
    tokens: '57M (about 10M less with the smaller versions proposed)',
    weeks: '2 to 3',
    window: {
      name: 'GW3 "Many bodies and the full fighter"',
      rows: ['A-AI-01','A-AI-06','A-AI-08','A-AI-09','A-CODE-05','A-COMBAT-04','A-COMBAT-06','A-COMBAT-12','A-MODES-02','A-WORLD-02'],
      note: 'The last window that takes rule changes. After it closes, an idea that changes a rule waits for after Alpha.',
    },
    directors: 'Game Design, Encounter Systems, Combat & Choreography, Simulation & Engine, Rendering, Camera, World & Environment, Controls & Game Feel, Art, Animation, Netcode, UI & UX, QA & Balance, Tools & Pipeline.',
    exit: [
      ['X-05', 'must pass', 'The smoke suite starts, finishes, rematches and leaves every mode Alpha ships (LAN on Windows; on Linux by the two-program check in CI).'],
      ['X-02', 'must pass', 'On this commit before the build reaches a friend, with a clip of the largest horde wave added to the standard clip set.'],
      ['X-10', 'frame record must pass; run length first reading', 'A horde run of 5 to 10 minutes with waves, respawn and a result screen; the frame record at the largest wave holds 60 on Orb\'s PC. The Deck\'s reading comes by bench file and is judged at A6.'],
      ['X-09', 'must pass', 'The supported line-ups are written down and each one is played from the menu.'],
      ['X-08 (LAN 2v2)', 'must pass', 'Five full matches, both forms of 2v2, on two real PCs.'],
      ['X-04', 'must pass', 'A scripted match reaches each form for each fighter; one still per form; a blow in flight when a transformation starts is handled the written way.'],
      ['X-03', 'must pass (the Alpha\'s bar)', 'The pad-driven coverage probe finds no cell without an outcome, and no duplicate inside the rows the bar names.'],
      ['X-13, X-14', 'must pass', 'All the pillars in one scripted match; the crater and trench ratios.'],
      ['X-11', 'must pass (the dials)', 'The same seed and choices give the same planet on both LAN PCs. The Windows-against-Linux comparison is first required at A5. **Proposed change (EP, 2026-11-13): the path\'s "one size" is superseded by the five planet sizes Orb added; the done test becomes "five sizes selectable, each generates and plays, frame cost read in a quiet window".**'],
      ['X-15 (third fighter)', 'must pass (resized)', 'The count of places in the code that name exactly two fighters is recorded, cannot rise, and is zero in the energy, stamina, body and forms systems.'],
    ],
  },
  {
    id: 'A5',
    title: 'A newcomer on a Deck, alone; the last numbers settle',
    goal: 'Someone who has never seen the game installs it from the itch.io page with a key, reads the notice, picks a mode, a fighter and a planet, plays, rematches, changes a setting that is still there next time, and sends a report, with only the tester guide and the Deck\'s own controls. The last tuning of numbers lands at the end, so the candidate that follows is frozen.',
    why: 'The risky halves of the newcomer\'s path were proven at A2. What is left is words, stills and one picture-quality picker, best written once the menus stop changing at A4.',
    orbPlays: 'The dress rehearsal: Orb installs on the second PC from the real itch.io page with a real key, following the guide and nothing else.',
    tokens: '16M',
    weeks: '1.5 to 3',
    window: {
      name: 'GW4 "Numbers only"',
      rows: ['A-AI-02','A-QA-05','A-QA-08'],
      note: 'At the end of the milestone. Data values only; no rule may change in this window. If a rule has to change it is priced as a scope change. At least three read-and-adjust rounds, each an overnight batch.',
    },
    directors: 'QA & Balance, UI & UX, Rendering, Audio, Tools & Pipeline, Legal, Narrative & Fighter Identity, Community & Marketing, Performance & Platform, Game Design, Encounter Systems.',
    exit: [
      ['X-02', 'must pass', 'On this commit before the build goes on a channel a friend holds a key to.'],
      ['X-18, X-19', 'must pass as a rehearsal', 'Install and first match from the guide alone, by Orb and the trusted second player; the real pass is at A6.'],
      ['X-22', 'must pass', 'The 1280 by 800 sweep finds no clipped or overlapping text and nothing under 9 px; 12 px is the aim.'],
      ['X-20', 'must pass', 'Settings survive a restart, quality level included.'],
      ['X-21, X-32', 'must pass', 'Legal\'s sign-off row for each paper a tester meets; privacy words the same in the package, the game and the note.'],
      ['X-11', 'must pass', 'The planet fingerprint matches between Windows and Linux in CI.'],
      ['X-12', 'recorded', 'The campaign decision is written with its reason.'],
      ['X-31', 'must pass', 'The A5 build is on the itch.io page on both channels and has been updated once and rolled back once.'],
      ['X-34', 'must pass', 'The shot list has rendered from A1 to A5 and the five sets sit side by side.'],
      ['X-06', 'must pass', 'Win-rate bands at each difficulty for a scripted player on Orb\'s scheme, with enough matches per cell to tell neighbouring bands apart; the balance between the two fighters re-read in the same window.'],
    ],
  },
  {
    id: 'A6',
    title: 'The Alpha candidate, frozen',
    goal: 'One commit passes every criterion from X-01 to X-34, two friends complete the checklist on their Steam Decks, and the feature freeze begins.',
    why: 'Nothing new is built here: this milestone is verification and people. After A6 passes, a new idea goes in the ideas log or comes to Orb as a scope change.',
    orbPlays: 'The candidate, exactly as the testers get it.',
    tokens: '13M (about 5M of checks and an 8M fix reserve)',
    weeks: '2.5 to 5, set by people: two friends\' time and one round of fixes',
    window: { name: 'none', rows: [], note: 'Rules and numbers are frozen from the end of A5. A fix that would change the fingerprint sends the candidate back to A5\'s window, and that is said out loud.' },
    directors: 'QA & Balance, Game Design, Encounter Systems, Performance & Platform, Tools & Pipeline, Legal and Accessibility (the gate re-read), Production Operations (the freeze).',
    exit: [
      ['X-01, X-35 (proposed)', 'must pass', 'Two outside testers on Steam Decks return signed checklists; no open bug of the top severity, and every open bug of the next severity seen by Orb and carried by name.'],
      ['X-02', 'must pass', 'Every gate green, records saved for this commit.'],
      ['X-06', 'must pass', 'Win-rate bands at each difficulty (Easy 60 to 80%, Medium 35 to 55%, Hard 10 to 30%), plus team and horde bands.'],
      ['X-23, X-24, X-26', 'must pass', '60 frames a second held on Orb\'s PC with no frame over 50 ms outside loading; the agreed Deck figure held, from a tester\'s bench file; loading under 15 s on Orb\'s PC and 30 s on the Deck.'],
      ['X-25', 'must pass', 'Two hours of computer against computer on Windows and Linux (and one friend\'s Deck) with no crash, hang or script error and memory growth under 10%.'],
      ['X-27 to X-34', 're-read', 'Re-read on the candidate; for X-27 a replay saved by the Linux build verifies on the Windows build; X-33: the freeze is recorded; X-34: the candidate\'s shots are in the archive.'],
      ['X-03, X-04, X-05, X-13, X-14, X-16, X-17', 're-run', 'Re-run on the candidate\'s commit, because the numbers moved at the end of A5.'],
    ],
  },
];

// The path's decisions table (04-path-to-alpha.md, "The decisions that are Orb's"), by the path's numbering.
// [number, decision, needed before (the path's "by the milestone that needs each answer"), milestone whose
// open list it appears in]. Status and Orb's words are in ../status.json.
export const DECISIONS = [
  [1, 'Make the 9 November build the default game on main, row by row, before any new feature work', 'day one of A1', 'A1'],
  [2, 'Default world: a new random planet each quick match (seed shown and saved); one fixed planet for a newcomer\x27s first match and for tests', 'day one of A1', 'A1'],
  [3, 'Globe ground, the crater look without the black fill and the meteor trail become the defaults; the terrain workshop of 9 November is after Alpha', 'day one of A1', 'A1'],
  [4, 'The look reference for every visible change: the 9 November globe build', 'day one of A1', 'A1'],
  [5, 'Flight speed 3500 as the default in every mode', 'day one of A1', 'A1'],
  [6, 'The old hero and villain meters: keep the comeback rule for every fighter, zero the rest now, remove the code after Alpha', 'day one of A1', 'A1'],
  [7, 'Desktop test builds for named testers (Windows, Linux); two friends with Decks for a first 30-minute session', 'A2 can close', 'A2'],
  [8, 'The report channel: a new private server, a tester-only channel, delete on request', 'A2 can close', 'A2'],
  [9, 'A restricted, key-only itch.io page under the working title, if Legal agrees; Orb does the account, page and upload tool', 'A2 can close', 'A2'],
  [10, 'Licence: all rights reserved through Alpha with a short permission page; public code decided at Beta', 'A2 can close', 'A2'],
  [11, 'How much of the stamina, energy and body loop is in Alpha (the whole loop as shared rules, numbers per fighter in data)', 'A2\x27s work-ahead starts (asked day one)', 'A2'],
  [12, 'How much gravity well, and does your stick move only you up close (asked after spike S2\x27s clip)', 'A2\x27s work-ahead starts (asked day one)', 'A2'],
  [13, 'LAN at Alpha: for Orb and the trusted second player only, Windows only', 'A2\x27s work-ahead starts (asked day one)', 'A2'],
  [14, 'Beam stages and the other "workshop this" items: before or after Alpha (the split)', 'A2\x27s work-ahead starts (asked day one)', 'A2'],
  [15, 'The move table\x27s bar for Alpha (the smaller table; the full one at Beta)', 'A4 starts (asked day one)', 'A3'],
  [16, 'Horde first size; couch 2v2 line-up; a computer partner; the custom planet\x27s dials', 'A4 starts', 'A3'],
  [17, 'A transformation: aura only or the body too; a second body colour per fighter in 2v2', 'A4 starts', 'A3'],
  [18, 'The campaign at Alpha: none (recorded as X-12)', 'A5 starts (asked day one)', 'A4'],
  [19, 'The frame-rate targets: 60 on Orb\x27s PC; the Deck\x27s confirmed after A2\x27s real reading', 'A5 (the Deck\x27s default quality) and A6', 'A5'],
  [20, 'A pad that drops out mid-match pauses with a notice; keyboard "works, a pad is recommended"', 'A5 starts', 'A4'],
  [21, 'Sound: a quiet fight with no music is acceptable; Orb does a ten-minute listening pass at A2', 'A5 starts', 'A4'],
  [22, 'Orb marks about 150 lines of tester-facing text; the fighters speak their approved lines; English only', 'A5 starts', 'A4'],
  [23, 'After the freeze, every new idea waits unless Orb lifts it in as a scope change', 'A6', 'A6'],
];
