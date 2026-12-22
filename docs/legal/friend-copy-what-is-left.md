# The friends' online copy: what is left (Windows, Mac, Linux)

Legal, 2026-12-21, for the EP. A screen, not legal advice. Made with AI assistance. Read from the records and the code on main; nothing was built or run. Longest first. The rules are in `outside-tester-gates.md` and `friend-copy-checklist.md`.

**In short:** one gate is red (the flash reading, G4). Behind it come the readings of the three real programs (G21) and the online build, which **refuses to build today** (`tools/friend-switches.json` has `"online": null`). Everything else is hours of checks or minutes of Orb's time.

## Open, longest first

| # | What | Gates and rows | Where it stands | Who | Cheapest way to close |
| :-- | :-- | :-- | :-- | :-- | :-- |
| 1 | **Flash reading of this copy's scenes** | G4, RL-328, RL-467 | **Red.** Last full read 9 December: 42 clips, 19 pass, 20 fail, 3 over; the game has changed a lot since, and two camera faults (GB-024, GB-025) were open when last recorded. Tools puts a full read at about 14 hours of Orb's PC, over two quiet nights, before any fixing | Tools, Camera, VFX, Rendering | Freeze the switch list, read once early to find the failures, and for each one either fix it or switch that row off (Orb's call: it is meant to be the full pre-alpha). Reduced mode only, since the copy is locked. Add to the same run: the posed building scene (RL-473: a four-building chain, an embed, a glance), a third-wave Pile-On scene (RL-463), the aura looks (RL-431), and the highest effects setting the menu offers (RL-358) |
| 2 | **Reading of each real program** | G21, RL-444, RL-449, RL-451, RL-454 | **Nothing read.** Windows runs so far are probes. A Windows run records about 85 minutes and analyses for 35; past Linux runs took 2 to 4 hours. The scene comparison has its compare tool but no reference run, and is not calibrated. **Mac is the unknown:** a hosted Mac may refuse scripted key presses | Tools | Do it after rows 1 and 3, once, per program. **Legal's suggestion, Orb's call: leave the Mac copy out of the first session.** Nobody has to miss out. That removes a whole reading, the Mac checklist rows (M1 to M6) and the key-press risk |
| 3 | **Online play inside the copy** | G19, G10, RL-339, W4, S10, RL-431 | **Not built into the friend package.** The online code is on main; the package still leaves `net/` out. G19 reopens and G10 needs rewriting | Tools, Netcode, UI, QA; Legal writes the two rows | Tools adds the online step, then **one** session between two internet connections covers all of it: warning on both computers by Host and by Join, privacy words before connecting, what Windows asks, no address or code in a saved report (G13), and the chosen aura showing on your own fighter in an online match (RL-431). If the aura cannot be seen online, its preview line comes out of the copy |
| 4 | **Orb's answers** | G9, G14, G15, G16 list, G8, W3 | **Waiting on Orb.** The testers' words are still marked draft; no report-channel line; no private chat per friend; the note's four questions unanswered | Orb, then Legal | One sitting: read the friend note and answer its four questions, give the report-channel line, make a private chat for each friend, for any Windows copy, ask what Smart App Control says (W3). **The yes to the build (G8) is asked last**: it names two adults and Windows and Linux (add Mac only if sent) and lasts 30 days |
| 5 | **Checks on the finished build** | G1, G2, G3, G6, G7, G11, G12, G13, G20, G22 | **Waiting on a named build.** Each is short once it exists | Tools, EP, Accessibility, QA | Name one commit, run them together. G22 also needs the two names added to Orb's private list and one run on Orb's PC |
| 6 | **The friends' own steps** | G16, G23, W5 | **Waiting** | Orb, the friends | Each replies "I have read the note and the README, I am an adult" in their own chat, then does a first start: see the flashing warning, close without starting |

## Already met

| Row | State |
| :-- | :-- |
| G5, G17 | Green |
| G18 | Green; it only matters if an itch.io page is used. Sending the file straight to each friend needs no page |
| RL-470 | Met if the build is d7eebdff9 or later, which all of today's main is |
| RL-467 (one reading per graphics tier) | No High tier exists in the program today, so one tier is read and named. If High arrives first, it ships locked off |
| RL-471, RL-473 (what the reading must show) | Beam, juggle, slam, crater, full charge, heavy bodies and felled buildings are reached by ordinary keys in Tools' probe. Two are not (a body hit into a building, the fastest body type): both are posed in row 1 |
| Music, online add-on, outside server | No music ships; the add-on's license texts are settled (RL-436); Orb has said yes to the friend, to Cloudflare's server and to the download |

## Two things to tell Orb early

- Orb plays against the friends on **the same friend copy**, not on Orb's own build.
- Matches are Orb with one friend. The two friends playing each other would show each a stranger's internet address, and needs both to agree and a new row.
