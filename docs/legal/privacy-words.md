# The privacy words: one set (A-LEGAL-12, RL-376)

Legal, 2026-12-06. A screen, not legal advice. **This page is the one source.** The package README, the About page and the tester note carry its blocks word for word. A change to any block is a new ruling, and the places change in the same commit.

The browser build keeps its own words (page-fixed-lines.md, the privacy line on "License and privacy"); they are not part of this set.

## The blocks

Each block is a quoted line. PW-1 to PW-3 are rulings made earlier and are **unchanged**; PW-4 to PW-6 gather what the tester documents already said into one wording each.

**PW-1. The desktop line** (RL-204; every desktop build)

> This game has no accounts and does not collect or send any personal data. It saves your settings on your computer. Your operating system or antivirus may check the file on its own.

**PW-2. Saved files** (RL-342; every desktop build, straight after PW-1)

> The game also keeps log files on your computer. When you save a report or a match, or after a run that did not close properly, it puts saved matches and copies of its logs in a report folder there. A saved match holds how the match was set up, what each player pressed, and how long the game took over recent frames, including any slow ones. It also holds your window's size, your screen's refresh rate, how much memory was free and the game settings you changed. The log copies record what the game did and when, and the name of your graphics card. For a match between two computers, they may also note how well the connection ran and whether each player used the keyboard or a controller. None of these files is sent anywhere unless you send it.

**PW-3. The two-PC link** (RL-342, RL-346; only a build that packs the network, which is Orb's and Orb 2's; never a testers' package, RL-339)

> This copy can also connect to one other PC on your own home network, only after you choose to host or join a match. The two games send each other the match setup, your button presses and checks that they still agree. No names or files are sent, and nothing goes to the internet. If the two games stop agreeing, a report is saved by itself. If Windows asks, allow private networks only; the note that came with the game says how to remove that permission.

**PW-4. Sending a report** (the testers' package only)

> Nothing leaves your computer unless you send it. The game does not send reports by itself. Orb's private report channel is on Discord, a service run by another company, with its own rules and privacy policy. The people in the channel can read your report and see your name there. What you send is also read with the help of AI services run by another company, so its contents leave Orb's computer. SAVE REPORT packs the whole report folder into one zip file, including matches you saved earlier. A saved match holds how the match was set up, what each player pressed, and how long the game took over recent frames, including any slow ones. It also holds your window's size, your screen's refresh rate, how much memory was free and the game settings you changed. The log copies record what the game did and when, and the name of your graphics card. For a match between two computers, they may also note how well the connection ran and whether each player used the keyboard or a controller. The game removes folder paths and your account and computer names from the log copies and from the zip, but it may not catch everything, so look before you send. Please put no personal details in a report: no real name, address, email or account names.

**PW-5. The download service** (the testers' package only; the same words as the itch.io page's account line, RL-271)

> You download the game through itch.io, a separate service run by another company, with its own rules and privacy policy. It will see your download. If you claim your key with a free itch.io account, Orb will see your account name, so use one with no personal details if you prefer. The game itself collects and sends nothing about you.

**PW-6. Deleting** (the testers' package only; **stands only if Orb says yes** to the deletion promise, RL-276, RL-273)

> If you ask, Orb will delete your report files and messages from the report channel, and Orb's own copies, within 14 days. Discord and those AI services may keep copies under their own rules, and Orb cannot remove what someone else has already saved.

## The friend's online copy (RL-425)

For the "friend online" package only, and its note (`friend-note.md`). That copy connects over the internet, so PW-1, PW-4 and PW-5 would be untrue in it: PW-7, PW-9 and PW-8 take their places (PW-7M on a Mac, PW-7L on Linux; the last sentence is the only difference). PW-2 and PW-6 are carried unchanged, and PW-3 is not used.

**PW-7. Online play** (in place of PW-1)

> This game has no accounts and sends nothing to a server of ours. It saves your settings on your computer. Your operating system or antivirus may check the file on its own. When you choose to play online, the game connects straight to the other player's game. You each learn the other's internet address, which shows roughly where you are, and a public server run by Cloudflare sees yours when the game looks it up. The two games send each other the match setup, your fighter's look, your button presses and checks that they still agree, encrypted. If they stop agreeing, a report is saved on your computer by itself. Send your code only to the other player, in a private message. If Windows asks, allow private networks only; the note that came with the game says how to remove that permission.

**PW-7M. Online play on a Mac** (PW-7 with its last sentence replaced; a Mac copy's README and note, RL-426)

> This game has no accounts and sends nothing to a server of ours. It saves your settings on your computer. Your operating system or antivirus may check the file on its own. When you choose to play online, the game connects straight to the other player's game. You each learn the other's internet address, which shows roughly where you are, and a public server run by Cloudflare sees yours when the game looks it up. The two games send each other the match setup, your fighter's look, your button presses and checks that they still agree, encrypted. If they stop agreeing, a report is saved on your computer by itself. Send your code only to the other player, in a private message. If your Mac asks whether the game may accept incoming connections, choose Allow; you can take that back in System Settings, under Network and then Firewall. If it asks about anything else, tell Orb what it said.

**PW-7L. Online play on Linux** (PW-7 with its last sentence replaced; a Linux copy's README and note, RL-453)

> This game has no accounts and sends nothing to a server of ours. It saves your settings on your computer. Your operating system or antivirus may check the file on its own. When you choose to play online, the game connects straight to the other player's game. You each learn the other's internet address, which shows roughly where you are, and a public server run by Cloudflare sees yours when the game looks it up. The two games send each other the match setup, your fighter's look, your button presses and checks that they still agree, encrypted. If they stop agreeing, a report is saved on your computer by itself. Send your code only to the other player, in a private message. Linux does not ask about the firewall, and the game changes nothing in it and opens no port. If online play does not connect, tell Orb.

**PW-8. The private download** (in place of PW-5)

> Orb sends you the download privately, through a file-sharing or download service run by another company, with its own rules and privacy policy. That company will see your download, and Orb may see your account name there, so use one with no personal details if you prefer.

**PW-9. Sending a report** (in place of PW-4; only its first sentence differs)

> No report leaves your computer unless you send it. The game does not send reports by itself. Orb's private report channel is on Discord, a service run by another company, with its own rules and privacy policy. The people in the channel can read your report and see your name there. What you send is also read with the help of AI services run by another company, so its contents leave Orb's computer. SAVE REPORT packs the whole report folder into one zip file, including matches you saved earlier. The game removes folder paths and your account and computer names from the log copies and from the zip, but it may not catch everything, so look before you send. Please put no personal details in a report: no real name, address, email or account names.

## Words for a copy with Play online beside the home network (RL-510)

PW-10a to PW-10f are for `READ-ME-FIRST.txt` (the two-PC note, `docs/net/lan-horde-build/`). They are written to be true in a two-PC build with or without Play online, so one file does for both. Everything else in the note stays. **PW-11** and **PW-12** are for the in-game About page and are true in every build.

**PW-10a. The note, "What this is"** (replaces that paragraph)

> What this is: Orb Combat EX for two, one of you on each PC: a Pile-On (the two of you together against waves of weaker fighters) or, where the host's screen offers it, a match against each other. The two PCs connect over your home network (Play over a network), or, if your game has a Play online row, over the internet. It's a private test and it has rough edges.

**PW-10b. The note, "WHO PLAYS"** (replaces its last sentence, the one that begins "Don't copy, record, share or post")

> Don't copy, record, share or post this folder, the screens, the main PC's address or an online code. Send a code only to the other player, in a private message.

**PW-10c. The note, step 2** (replaces the step)

> 2. For Play over a network, both PCs must be on the same home network, with no guest or shared Wi-Fi. For Play online they need not be. Either way: no ZeroTier or other member network, no port forwarding, no tunnel, and Windows on each PC must call its network Private: Settings, Network and internet, your network, then Private.

**PW-10d. The note, a new line after step 5**

> If your game has a Play online row, you can play over the internet instead: choose it on both PCs and follow the screen. You each learn the other's internet address, which shows roughly where you are, and a public server run by Cloudflare sees yours.

**PW-10e. The note, its first line** (RL-511)

> Orb Combat EX: for two, one of you on each PC

**PW-10f. The note, "If something goes wrong"** (RL-512; replaces the sentence "If one PC closes or drops, the other carries on alone.")

> If one PC closes or drops, the computer takes over that player's fighter and the match goes on.

**PW-11. The About page, privacy** (replaces the first two sentences of each of the three "License and privacy" privacy lines: "This game collects ... its own server logs.")

> This game has no accounts and collects no personal data for its makers. Where it offers Play online and you choose it, your game connects straight to the other player's: you each learn the other's internet address, which shows roughly where you are, and a public server run by Cloudflare sees yours. The web version is hosted on GitHub Pages, which keeps its own server logs.

**PW-12. The About page, the clipboard sentence** (replaces "nothing is sent by the game." in the first of the three lines)

> the game does not send it.

On the About page PW-11 takes the place of PW-1: a page that showed PW-1 would be untrue in a copy with Play online. PW-1 stays where it is in the README and tester note of a build without it.

## Which place carries which block

| Block | Package README | About page (a program) | Tester note |
| :--- | :--- | :--- | :--- |
| PW-1 | every desktop package, as the PRIVACY section's first paragraph | yes | yes |
| PW-2 | every desktop package, as its second | yes | yes |
| PW-3 | only a package that packs the network, as its third | only a build that packs the network | no |
| PW-4 | testers' package: the start of "What leaves your computer" | no (see below) | yes |
| PW-5 | testers' package: the end of "Who this build is for" | no | yes |
| PW-6 | testers' package: the end of "What leaves your computer" | no | yes |

Words around a block (how to save a report, where the channel is, headings, the markers for Orb) belong to the place and may differ. The block's sentences may not, and none may be shortened, reordered or paraphrased.

**Why the About page does not carry PW-4 to PW-6.** The About page is the same in every desktop build, and a build cannot know which report channel is the testers'. PW-2 already tells every player that nothing in the report folder is sent unless they send it. The testers' own words, which do name the channel, are inside the package they run (its README) and in the note beside it.

**Files and lines (at 2026-12-06):**

| Place | Where the words are |
| :--- | :--- |
| Package README | `tools/desktop-package.mjs` lines 103 to 107 (`PRIVACY`, `LOG_FILES`, `NETWORK`: PW-1 to PW-3, unchanged) and 157 to 163 (the order); the testers' sections in `tools/site-tester.json` (`tester[0]` "who": PW-5; `tester[2]` "leaves": PW-4, PW-6); Legal's copy of those sections in `tester-folder-notices.md` |
| About page | `ui/data/howto.json`: UI's parked "Privacy" page (`docs/ui/pending/privacy-words/`) carries PW-1 to PW-3; the browser's "License and privacy" items keep their own words |
| Tester note | `docs/legal/alpha-tester-note.md`, section "Your privacy" |

Also quoting a block, to be kept equal by whoever owns them: `docs/production/orb-sitting.md` part 4 (PW-6: it says "report server", where the block says "report channel") and the homework page "What your friends are told" (a copy of the testers' README).

## What holds it together

- `tools/desktop-package-selftest.mjs`: the constants `PRIVACY`, `LOG_FILES` and `NETWORK` equal PW-1 to PW-3 here; the testers' sections and the tester note carry PW-4 to PW-6. A change to either side fails the self-test, which runs in CI. (Parked: `docs/legal/pending/privacy-one-set/`.)
- UI's `hud_check` row "privacy words" already reads the About page, the README and the tester note against `page-fixed-lines.md` for PW-1 to PW-3.
- The package check refuses a network paragraph without the network and the network without the paragraph (RL-342).

**If Orb says no to PW-6:** remove it from the testers' README (`tools/site-tester.json`, `tester-folder-notices.md`), the tester note and `orb-sitting.md` together, and strike PW-6 here.

**If the report channel moves off Discord:** PW-4 and PW-6 name Discord and are a new ruling.
